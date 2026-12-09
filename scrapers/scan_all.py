"""
🚀 Scan All Competitors (Tier-Aware Scheduler Wrapper)
يفحص الأسواق المستحقة فقط حسب باقة المستخدم:
- pro: كل 6 ساعات
- free: كل 24 ساعة
(مع دعم --force-all للتشغيل اليدوي القسري عند الحاجة)
"""
import os
import sys
import logging
import argparse
from pathlib import Path

SCRAPERS_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRAPERS_DIR))

from dotenv import load_dotenv

load_dotenv(SCRAPERS_DIR / ".env")

from main import VeloraScraper

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s",
    datefmt="%H:%M:%S",
)
logger = logging.getLogger("ScanAll")


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Velora — Tier-Aware Scan All Markets"
    )
    parser.add_argument(
        "--force-all",
        "-f",
        action="store_true",
        help="Force scan ALL competitors regardless of tier interval",
    )
    args = parser.parse_args()

    print("\n" + "=" * 70)
    print("🚀 Velora — Tier-Aware Market Scan")
    print("=" * 70)

    if not os.getenv("SUPABASE_URL") or not os.getenv("SUPABASE_SERVICE_ROLE_KEY"):
        logger.error("❌ Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY")
        sys.exit(1)

    scraper = VeloraScraper()
    if not scraper.initialize():
        logger.error("❌ Failed to initialize VeloraScraper")
        sys.exit(1)

    stats = scraper.run_dynamic_mode(force_all=args.force_all)

    if stats.scanned > 0 and stats.succeeded == 0 and stats.failed > 0:
        logger.error("❌ Scan run finished with failures and zero successes")
        sys.exit(1)


if __name__ == "__main__":
    main()