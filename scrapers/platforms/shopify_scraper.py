"""
🛍️ Shopify Scraper — Enhanced & Resilient Edition
Methods:
1. /products.json (official endpoint — fastest & most reliable)
2. robots.txt → sitemap.xml → product sub-sitemaps
3. Direct /sitemap_products_1.xml
4. /collections/all (HTML fallback)
+ Homepage warm-up (cookies) to bypass simple WAFs
"""
import httpx
import logging
import re
import json
import time
from typing import List, Dict, Any, Optional
from concurrent.futures import ThreadPoolExecutor, as_completed

logger = logging.getLogger(__name__)

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8",
    "Accept-Language": "en-US,en;q=0.9",
    "Cache-Control": "no-cache",
    "Sec-Ch-Ua": '"Chromium";v="126", "Google Chrome";v="126", "Not-A.Brand";v="8"',
    "Sec-Ch-Ua-Mobile": "?0",
    "Sec-Ch-Ua-Platform": '"Windows"',
    "Sec-Fetch-Dest": "document",
    "Sec-Fetch-Mode": "navigate",
    "Sec-Fetch-Site": "none",
    "Upgrade-Insecure-Requests": "1",
}

# ★ FIX: Raised internal cap so main.py's tier-based limit (300/1000/2500) controls the final count.
# 10 pages × 250 = 2500 max — enough for Pro Plus; main.py will trim to the tier's actual cap.
MAX_PRODUCTS = 2500
MAX_JSON_PAGES = 10  # 10 pages × 250 = 2500 (matches MAX_PRODUCTS)
MAX_WORKERS = 4


def _make_client() -> httpx.Client:
    return httpx.Client(
        timeout=30.0,
        follow_redirects=True,
        headers=HEADERS,
        limits=httpx.Limits(max_connections=10, max_keepalive_connections=5),
    )


def _warm_up(client: httpx.Client, url: str) -> str:
    """Visit homepage first: collects cookies + resolves final base URL (www vs non-www)."""
    try:
        resp = client.get(url)
        base = str(resp.url).rstrip("/")
        logger.info(f"🏠 Warm-up OK → base URL: {base}")
        return base
    except Exception as e:
        logger.warning(f"⚠️ Warm-up failed: {e}")
        return url.rstrip("/")


def _get_sitemap_from_robots(client: httpx.Client, base_url: str) -> Optional[str]:
    """Check robots.txt for hidden sitemap locations."""
    try:
        resp = client.get(f"{base_url}/robots.txt")
        if resp.status_code == 200:
            for line in resp.text.splitlines():
                if line.lower().startswith("sitemap:"):
                    return line.split(":", 1)[1].strip()
    except Exception:
        pass
    return None


# ═══════════════════════════════════════════════════════
# METHOD 1 — /products.json (official Shopify endpoint)
# ═══════════════════════════════════════════════════════
def _method_products_json(client: httpx.Client, base_url: str) -> List[Dict[str, Any]]:
    logger.info("📡 Method 1: /products.json ...")
    products: List[Dict[str, Any]] = []

    for page in range(1, MAX_JSON_PAGES + 1):
        if len(products) >= MAX_PRODUCTS:
            break
        try:
            resp = client.get(
                f"{base_url}/products.json",
                params={"page": page, "limit": 250},
            )
            if resp.status_code != 200:
                logger.info(f"   → status {resp.status_code}, stopping pagination")
                break

            batch = resp.json().get("products", [])
            if not batch:
                break

            for p in batch:
                if len(products) >= MAX_PRODUCTS:
                    break
                
                variants = p.get("variants") or []
                images = p.get("images") or []

                price = 0.0
                sku = ""
                if variants:
                    try:
                        price = float(variants[0].get("price") or 0)
                    except (TypeError, ValueError):
                        price = 0.0
                    sku = variants[0].get("sku") or ""

                # Skip products with no valid price
                if price <= 0:
                    continue

                products.append({
                    "title": (p.get("title") or "Unknown Product").strip(),
                    "product_url": f"{base_url}/products/{p.get('handle', '')}",
                    "image_url": (images[0].get("src", "") if images else "").strip(),
                    "current_price": price,
                    "sku": sku,
                })

            logger.info(f"   → page {page}: +{len(batch)} products (total {len(products)})")

            if len(batch) < 250:
                break

        except Exception as e:
            logger.warning(f"   → error on page {page}: {e}")
            break

    if products:
        logger.info(f"✅ Method 1 OK: {len(products)} products")
    return products[:MAX_PRODUCTS]


# ═══════════════════════════════════════════════════════
# METHODS 2-4 — collect product URLs (sitemaps / collections)
# ═══════════════════════════════════════════════════════
def _collect_product_urls(client: httpx.Client, base_url: str) -> List[str]:
    urls: List[str] = []
    seen = set()

    def add_urls(new_urls):
        for u in new_urls:
            norm = u.split('?')[0].split('#')[0].lower()
            if norm not in seen and len(urls) < MAX_PRODUCTS:
                seen.add(norm)
                urls.append(u)

    # Method 2: robots.txt → sitemap.xml → product sub-sitemaps
    logger.info("📡 Method 2: Checking robots.txt & sitemap.xml ...")
    sitemap_url = _get_sitemap_from_robots(client, base_url) or f"{base_url}/sitemap.xml"
    
    try:
        resp = client.get(sitemap_url)
        if resp.status_code == 200:
            # Look for product sub-sitemaps
            sub_sitemaps = re.findall(r"<loc>([^<]*products[^<]*\.xml)</loc>", resp.text, re.I)
            if sub_sitemaps:
                for sub in sub_sitemaps[:3]:  # Limit to first 3 sub-sitemaps
                    try:
                        r2 = client.get(sub)
                        if r2.status_code == 200:
                            add_urls(re.findall(r"<loc>(https?://[^<]+/products/[^<]+)</loc>", r2.text, re.I))
                    except Exception:
                        pass
            else:
                add_urls(re.findall(r"<loc>(https?://[^<]+/products/[^<]+)</loc>", resp.text, re.I))
    except Exception as e:
        logger.warning(f"   → error: {e}")

    # Method 3: direct sitemap_products_1.xml
    if not urls:
        logger.info("📡 Method 3: /sitemap_products_1.xml ...")
        try:
            resp = client.get(f"{base_url}/sitemap_products_1.xml")
            if resp.status_code == 200:
                add_urls(re.findall(r"<loc>(https?://[^<]+/products/[^<]+)</loc>", resp.text, re.I))
        except Exception as e:
            logger.warning(f"   → error: {e}")

    # Method 4: /collections/all (HTML product links)
    if not urls:
        logger.info("📡 Method 4: /collections/all ...")
        for page in range(1, 4):  # Limit to 3 pages to save budget
            try:
                resp = client.get(f"{base_url}/collections/all", params={"page": page})
                if resp.status_code != 200:
                    break
                found = re.findall(r'href="(/products/[^"?#]+)', resp.text)
                if not found:
                    break
                add_urls([base_url + f for f in found])
            except Exception:
                break

    logger.info(f"🔗 Collected {len(urls)} unique product URLs")
    return urls


# ═══════════════════════════════════════════════════════
# Product page extraction (JSON-LD → og/meta fallback)
# ═══════════════════════════════════════════════════════
def extract_product_data(url: str, client: httpx.Client) -> Optional[Dict[str, Any]]:
    try:
        response = client.get(url)
        if response.status_code != 200:
            return None
        html = response.text

        # --- Enhanced JSON-LD ---
        for ld_match in re.finditer(r'<script type="application/ld\+json"[^>]*>(.*?)</script>', html, re.DOTALL | re.I):
            try:
                # Clean up potential JS comments inside JSON
                json_str = re.sub(r'^\s*//.*', '', ld_match.group(1), flags=re.MULTILINE)
                data = json.loads(json_str)
            except json.JSONDecodeError:
                continue

            nodes = data if isinstance(data, list) else [data]
            if isinstance(data, dict) and "@graph" in data:
                nodes = data["@graph"]

            for node in nodes:
                if not isinstance(node, dict):
                    continue
                if "Product" not in str(node.get("@type", "")):
                    continue

                # Handle AggregateOffer or single Offer
                offers = node.get("offers") or {}
                if isinstance(offers, list):
                    offers = offers[0] if offers else {}
                
                price = 0.0
                if isinstance(offers, dict):
                    try:
                        # Try lowPrice first (for variants), then price
                        price = float(offers.get("lowPrice") or offers.get("price") or 0)
                    except (TypeError, ValueError):
                        price = 0.0

                if price > 0:
                    image = node.get("image", "")
                    if isinstance(image, list):
                        image = image[0] if image else ""
                    elif isinstance(image, dict):
                        image = image.get("url", "")

                    return {
                        "title": (node.get("name") or "Unknown Product").strip(),
                        "product_url": url,
                        "image_url": str(image).strip(),
                        "current_price": price,
                        "sku": "",
                    }

        # --- Fallback: og tags + inline price ---
        title_m = re.search(r'<meta property="og:title" content="([^"]+)"', html, re.I) or \
                  re.search(r"<title>(.*?)</title>", html, re.DOTALL | re.I)
        if not title_m:
            return None

        image_m = re.search(r'<meta property="og:image" content="([^"]+)"', html, re.I)
        # Look for price in various formats
        price_m = re.search(r'"price"\s*:\s*(\d+\.?\d*)', html) or \
                  re.search(r'itemprop="price" content="([^"]+)"', html, re.I)

        try:
            price = float(price_m.group(1)) if price_m else 0.0
        except (TypeError, ValueError):
            price = 0.0

        if price > 0:
            return {
                "title": title_m.group(1).strip(),
                "product_url": url,
                "image_url": image_m.group(1).strip() if image_m else "",
                "current_price": price,
                "sku": "",
            }

    except Exception as e:
        logger.debug(f"Failed to scrape {url}: {e}")
        return None


# ═══════════════════════════════════════════════════════
# MAIN ENTRY POINT
# ═══════════════════════════════════════════════════════
def scrape_shopify(store_url: str) -> List[Dict[str, Any]]:
    parsed_products: List[Dict[str, Any]] = []

    with _make_client() as client:
        base_url = _warm_up(client, store_url)

        # Method 1: products.json (Always try this first, it's the most reliable)
        parsed_products = _method_products_json(client, base_url)

        # Methods 2-4 if Method 1 failed or returned 0 products
        if not parsed_products:
            product_urls = _collect_product_urls(client, base_url)

            if product_urls:
                logger.info(f"🚀 Scraping {len(product_urls)} product pages ({MAX_WORKERS} workers)...")
                with ThreadPoolExecutor(max_workers=MAX_WORKERS) as executor:
                    futures = {
                        executor.submit(extract_product_data, u, client): u
                        for u in product_urls
                    }
                    for i, future in enumerate(as_completed(futures), 1):
                        result = future.result()
                        if result and result.get("current_price", 0) > 0:
                            parsed_products.append(result)
                        
                        if i % 25 == 0:
                            logger.info(f"⏳ Progress: {i}/{len(product_urls)} pages ({len(parsed_products)} valid)")
                        
                        # Early stop if we hit the limit
                        if len(parsed_products) >= MAX_PRODUCTS:
                            break

    # Final deduplication and capping
    seen_urls = set()
    final_products = []
    for p in parsed_products:
        if p["product_url"] not in seen_urls and len(final_products) < MAX_PRODUCTS:
            seen_urls.add(p["product_url"])
            final_products.append(p)

    logger.info(f"✅ Successfully scraped {len(final_products)} products.")
    return final_products