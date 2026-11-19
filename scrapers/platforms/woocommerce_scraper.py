"""
🔌 WooCommerce Scraper — Enhanced Edition
Methods (tried in order, cheapest first):
1. /wp-json/wc/store/v1/products (public Store API, no auth needed)
2. /product-sitemap.xml → /sitemap.xml
3. /shop/ HTML pagination
4. In-page /product/ links from homepage
+ JSON-LD + OpenGraph fallback on product pages
"""
import logging
import json
import re
import time
from typing import List, Dict, Any, Optional, Tuple
from urllib.parse import urljoin, urlparse

from bs4 import BeautifulSoup
from curl_cffi import requests as curl_requests

logger = logging.getLogger('WooCommerceScraper')

IMPERSONATE = "chrome120"
TIMEOUT = 30.0

MAX_PRODUCTS = 300
MAX_PDP_FETCH = 80
MAX_API_PAGES = 12
API_PAGE_SIZE = 50
REQUEST_BUDGET = 120
EARLY_STOP_PRODUCTS = 250

_RETRY_AFTER_CAP = 30.0
_TRANSIENT_RETRIES = 2
_BACKOFF_BASE = 2.0

_WOO_MARKERS = (
    "wp-content/plugins/woocommerce",
    "woocommerce_params",
    "wc-cart-fragments",
    "wc-api",
    "wp-json/woo",
    "wp-json/wc",
)

_PRODUCT_HREF_RE = re.compile(r"/(product|shop|store|item)s?/[^/?#]+", re.I)
_LOC_RE = re.compile(r"<loc>\s*(.*?)\s*</loc>", re.I | re.S)
_CHILD_SITEMAP_RE = re.compile(r"sitemap[^<]*product[^<]*\.xml", re.I)

_HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
        "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
    ),
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8",
    "Accept-Language": "en-US,en;q=0.9",
    "Accept-Encoding": "gzip, deflate, br",
    "Connection": "keep-alive",
    "Upgrade-Insecure-Requests": "1",
    "Sec-Fetch-Dest": "document",
    "Sec-Fetch-Mode": "navigate",
    "Sec-Fetch-Site": "none",
    "Sec-Fetch-User": "?1",
    "Cache-Control": "max-age=0",
}
_JSON_HEADERS = dict(_HEADERS)
_JSON_HEADERS.update({
    "Accept": "application/json,text/html;q=0.9,*/*;q=0.8",
    "Sec-Fetch-Dest": "empty",
    "Sec-Fetch-Mode": "cors",
    "Sec-Fetch-Site": "same-origin",
})


def _norm_url(u: Optional[str]) -> str:
    if not u:
        return ""
    s = str(u).strip().lower()
    s = re.sub(r"^https?://", "", s)
    s = re.sub(r"^www\.", "", s)
    s = s.split("?")[0].split("#")[0].rstrip("/")
    return s


def _abs(base: str, href: Optional[str]) -> str:
    if not href:
        return ""
    href = str(href).strip()
    if href.startswith("//"):
        href = "https:" + href
    return urljoin(base + "/", href)


def _to_float(x: Any) -> float:
    try:
        v = float(str(x).replace(",", "").replace("$", "").replace("€", "").strip())
        return v if v == v and v not in (float("inf"), float("-inf")) else 0.0
    except (TypeError, ValueError):
        return 0.0


class _Budget:
    def __init__(self, total: int) -> None:
        self.left = total

    def spend(self, n: int = 1) -> bool:
        if self.left < n:
            return False
        self.left -= n
        return True


def _retry_after(resp: Any) -> float:
    try:
        raw = resp.headers.get("Retry-After")
    except Exception:
        raw = None
    if not raw:
        return 0.0
    try:
        return max(0.0, float(raw))
    except (TypeError, ValueError):
        return _BACKOFF_BASE


def _get(session: Any, url: str, budget: _Budget,
         headers: Optional[Dict[str, str]] = None,
         as_json: bool = False) -> Tuple[Optional[str], Optional[int]]:
    if not budget.spend():
        return None, None
    h = headers or (_JSON_HEADERS if as_json else _HEADERS)
    last_status: Optional[int] = None
    transient_left = _TRANSIENT_RETRIES
    allow_429 = True
    while True:
        try:
            resp = session.get(url, headers=h, timeout=TIMEOUT)
            last_status = getattr(resp, "status_code", None)
            if last_status == 429:
                if allow_429:
                    allow_429 = False
                    wait = min(max(_retry_after(resp) or _BACKOFF_BASE, 1.0), _RETRY_AFTER_CAP)
                    logger.info(f"⏳ 429 on {url}; one backoff {wait:.0f}s")
                    time.sleep(wait)
                    if not budget.spend():
                        return None, 429
                    continue
                return None, 429
            if last_status is not None and last_status >= 400:
                return None, last_status
            return resp.text, last_status
        except Exception as te:
            if transient_left > 0:
                transient_left -= 1
                step = _TRANSIENT_RETRIES - transient_left
                wait = min(_BACKOFF_BASE * (2 ** (step - 1)), _RETRY_AFTER_CAP)
                logger.info(f"⏳ transient {type(te).__name__} on {url}; retry in {wait:.0f}s")
                time.sleep(wait)
                if not budget.spend():
                    return None, last_status
                continue
            logger.warning(f"⚠️ fetch exhausted on {url}: {te}")
            return None, last_status


def _looks_woocommerce(html: str) -> bool:
    t = (html or "").lower()
    return any(m in t for m in _WOO_MARKERS)


def _parse_jsonld_products(html: str, page_url: str) -> List[Dict[str, Any]]:
    out: List[Dict[str, Any]] = []
    try:
        soup = BeautifulSoup(html, "html.parser")
    except Exception:
        return out
    for script in soup.find_all("script", type="application/ld+json"):
        try:
            data = json.loads(script.string or "")
        except (json.JSONDecodeError, TypeError, ValueError):
            continue
        nodes = data.get("@graph", [data]) if isinstance(data, dict) else (data if isinstance(data, list) else [])
        if not isinstance(nodes, list):
            nodes = [nodes]
        for item in nodes:
            if not isinstance(item, dict):
                continue
            t = item.get("@type", "")
            if "Product" not in str(t):
                continue
            offers = item.get("offers", {})
            if isinstance(offers, list):
                offers = offers[0] if offers else {}
            if not isinstance(offers, dict):
                offers = {}
            price = _to_float(offers.get("price", offers.get("lowPrice", 0)))
            name = str(item.get("name", "")).strip()
            image = item.get("image", "")
            if isinstance(image, list):
                image = image[0] if image else ""
            canonical = str(item.get("url", "")).strip() or page_url
            if name and price > 0:
                out.append({
                    "title": name,
                    "current_price": price,
                    "product_url": canonical,
                    "image_url": str(image).strip(),
                    "currency": str(offers.get("priceCurrency", "USD")).strip(),
                })
    return out


def _parse_meta_products(html: str, page_url: str) -> List[Dict[str, Any]]:
    try:
        soup = BeautifulSoup(html, "html.parser")
    except Exception:
        return []
    title = soup.find("meta", property="og:title") or soup.find("meta", property="product:title")
    price_meta = (soup.find("meta", property="product:price:amount") or
                  soup.find("meta", property="og:price:amount") or
                  soup.find("meta", itemprop="price"))
    image_meta = soup.find("meta", property="og:image")
    if not (title and price_meta):
        return []
    price = _to_float(price_meta.get("content", 0))
    if price <= 0:
        return []
    return [{
        "title": str(title.get("content", "Unknown Product")).strip(),
        "current_price": price,
        "product_url": page_url,
        "image_url": str(image_meta.get("content", "")).strip() if image_meta else "",
        "currency": "USD",
    }]


def _parse_one_pdp(html: str, page_url: str) -> List[Dict[str, Any]]:
    prods = _parse_jsonld_products(html, page_url)
    if not prods:
        prods = _parse_meta_products(html, page_url)
    for p in prods:
        if not p.get("product_url") or p["product_url"].startswith("/"):
            p["product_url"] = page_url
    return prods


def _woo_store_api(session: Any, base: str, budget: _Budget) -> List[Dict[str, Any]]:
    """Method 1: WooCommerce public Store API (no auth needed on modern Woo)."""
    out: List[Dict[str, Any]] = []
    for page in range(1, MAX_API_PAGES + 1):
        if len(out) >= MAX_PRODUCTS or not budget.spend():
            break
        url = f"{base}/wp-json/wc/store/v1/products?page={page}&per_page={API_PAGE_SIZE}"
        text, status = _get(session, url, budget, as_json=True)
        if status != 200 or not text:
            break
        try:
            items = json.loads(text)
        except (json.JSONDecodeError, TypeError):
            break
        if not isinstance(items, list) or not items:
            break
        for it in items:
            if not isinstance(it, dict):
                continue
            title = str(it.get("name") or it.get("title", "")).strip()
            price_str = str(it.get("price") or it.get("price_html", "") or "0")
            price = _to_float(re.sub(r"[^\d.,]", "", price_str))
            if price <= 0:
                price_str = str(it.get("prices", {}).get("price") or it.get("prices", {}).get("regular_price") or "0")
                price = _to_float(re.sub(r"[^\d.,]", "", price_str))
            permalink = str(it.get("permalink") or it.get("slug", "")).strip()
            if not permalink.startswith("http"):
                permalink = f"{base}/product/{permalink}" if permalink else base
            images = it.get("images") or []
            image = ""
            if isinstance(images, list) and images and isinstance(images[0], dict):
                image = str(images[0].get("src", "")).strip()
            if not (title and price > 0):
                continue
            out.append({
                "title": title,
                "current_price": price,
                "product_url": permalink,
                "image_url": image,
                "currency": "USD",
            })
            if len(out) >= MAX_PRODUCTS:
                break
    return out


def _sitemap_product_urls(session: Any, base: str, budget: _Budget) -> List[str]:
    urls: List[str] = []
    text, status = _get(session, f"{base}/product-sitemap.xml", budget)
    if status != 200 or not text:
        text, status = _get(session, f"{base}/sitemap.xml", budget)
    if status != 200 or not text:
        return urls
    locs = [m.group(1).strip() for m in _LOC_RE.finditer(text) if m.group(1).strip()]
    children = [u for u in locs if _CHILD_SITEMAP_RE.search(u)]
    if children and not any(_PRODUCT_HREF_RE.search(u) for u in locs):
        child = children[0]
        ctext, cstatus = _get(session, child, budget)
        if cstatus == 200 and ctext:
            locs += [m.group(1).strip() for m in _LOC_RE.finditer(ctext) if m.group(1).strip()]
    seen = set()
    for u in locs:
        if _PRODUCT_HREF_RE.search(u):
            n = _norm_url(u)
            if n and n not in seen:
                seen.add(n)
                urls.append(u)
            if len(urls) >= MAX_PDP_FETCH:
                break
    return urls


def _shop_page_urls(session: Any, base: str, budget: _Budget) -> List[str]:
    urls: List[str] = []
    seen = set()
    for page in range(1, 6):
        if not budget.spend():
            break
        url = f"{base}/shop/page/{page}/" if page > 1 else f"{base}/shop/"
        text, status = _get(session, url, budget)
        if status != 200 or not text:
            if page == 1:
                url = f"{base}/store/"
                text, status = _get(session, url, budget)
            if status != 200 or not text:
                break
        try:
            soup = BeautifulSoup(text, "html.parser")
        except Exception:
            break
        found = False
        for a in soup.find_all("a", href=True):
            href = a["href"]
            if not _PRODUCT_HREF_RE.search(href):
                continue
            absolute = _abs(base, href)
            n = _norm_url(absolute)
            if n and n not in seen:
                seen.add(n)
                urls.append(absolute)
                found = True
            if len(urls) >= MAX_PDP_FETCH:
                break
        if not found or len(urls) >= MAX_PDP_FETCH:
            break
    return urls


def _in_page_product_links(html: str, base: str) -> List[str]:
    try:
        soup = BeautifulSoup(html, "html.parser")
    except Exception:
        return []
    seen, urls = set(), []
    for a in soup.find_all("a", href=True):
        href = a["href"]
        if not _PRODUCT_HREF_RE.search(href):
            continue
        absolute = _abs(base, href)
        n = _norm_url(absolute)
        if n and n not in seen:
            seen.add(n)
            urls.append(absolute)
        if len(urls) >= MAX_PDP_FETCH:
            break
    return urls


def _crawl_pdps(session: Any, urls: List[str], budget: _Budget) -> List[Dict[str, Any]]:
    out: List[Dict[str, Any]] = []
    for u in urls:
        if len(out) >= EARLY_STOP_PRODUCTS or not budget.spend():
            break
        text, status = _get(session, u, budget)
        if status != 200 or not text:
            continue
        out.extend(_parse_one_pdp(text, u))
        if len(out) >= MAX_PRODUCTS:
            break
    return out


def scrape_woocommerce(url: str) -> List[Dict[str, Any]]:
    """Entry point. Contract: returns List[Dict] with title/product_url/current_price/image_url."""
    logger.info(f"Starting WooCommerce scrape for {url}")
    products: List[Dict[str, Any]] = []
    budget = _Budget(REQUEST_BUDGET)
    session = None

    try:
        if "://" not in url:
            url = "https://" + url.lstrip("/")
        parsed = urlparse(url)
        if not parsed.netloc:
            logger.warning(f"⚠️ unparseable url {url!r}; returning []")
            return []
        base = f"{parsed.scheme}://{parsed.netloc}"

        session = curl_requests.Session(impersonate=IMPERSONATE)

        # Stage 0: fetch homepage
        html, status = _get(session, url, budget)
        if status != 200 or not html:
            logger.warning(f"❌ could not fetch homepage for {url}; returning []")
            return []

        # Baseline: featured products on homepage
        products.extend(_parse_jsonld_products(html, url))
        if len(products) < 3:
            products.extend(_parse_meta_products(html, url))

        # Stage 1: WooCommerce public Store API (cheapest, most reliable)
        if _looks_woocommerce(html) or len(products) < 3:
            logger.info("🔌 Trying WooCommerce Store API (/wp-json/wc/store/v1/products)")
            api_products = _woo_store_api(session, base, budget)
            if api_products:
                products = api_products
                logger.info(f"✅ WooCommerce Store API yielded {len(products)} products")

        # Stage 2: sitemap-discovered PDPs
        if len(products) < 3:
            logger.info("🗺️ trying product-sitemap.xml / sitemap.xml")
            pdp_urls = _sitemap_product_urls(session, base, budget)
            if pdp_urls:
                products.extend(_crawl_pdps(session, pdp_urls, budget))

        # Stage 3: /shop/ HTML pagination
        if len(products) < 3:
            logger.info("🛍️ trying /shop/ HTML pages")
            shop_urls = _shop_page_urls(session, base, budget)
            if shop_urls:
                products.extend(_crawl_pdps(session, shop_urls, budget))

        # Stage 4: in-page /product/ links as last resort
        if len(products) < 3:
            logger.info("🔗 trying in-page product links")
            link_urls = _in_page_product_links(html, base)
            if link_urls:
                products.extend(_crawl_pdps(session, link_urls, budget))

        # De-duplicate by normalized product_url
        seen, deduped = set(), []
        for p in products:
            n = _norm_url(p.get("product_url"))
            if not n or n in seen:
                continue
            seen.add(n)
            deduped.append(p)
            if len(deduped) >= MAX_PRODUCTS:
                break

        logger.info(f"✅ Successfully extracted {len(deduped)} products via WooCommerce scraper")
        return deduped

    except Exception as e:
        logger.error(f"❌ WooCommerce scraper failed for {url}: {e}")
        return []
    finally:
        if session is not None:
            try:
                session.close()
            except Exception:
                pass