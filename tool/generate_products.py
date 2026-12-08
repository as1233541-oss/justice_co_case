#!/usr/bin/env python3
"""Recreates assets/data/products.json with 48 sample products.

Run from the project root:   python3 tool/generate_products.py

The random seed is fixed, so every run writes the same file. All products and
prices are made-up sample data. Images come from the free picsum.photos
placeholder service (the same seed always returns the same picture).
"""
import json
import random
from pathlib import Path

SEED = 42

# 6 categories x 8 products = 48 products (the task asks for 40-60).
CATALOGUE = {
    "Planning": ["Daily Planner", "Weekly Planner", "Sprint Board", "Goal Tracker",
                 "Roadmap Builder", "Habit Tracker", "Time Blocker", "Project Timeline"],
    "Focus": ["Focus Timer", "Pomodoro Pack", "Distraction Blocker", "Deep Work Mode",
              "Break Reminder", "Ambient Sounds", "Daily Streaks", "Focus Stats"],
    "Collaboration": ["Team Inbox", "Shared Boards", "Comment Threads", "Mentions Pack",
                      "Guest Access", "Meeting Notes", "Status Updates", "Team Calendar"],
    "Automation": ["Rule Builder", "Recurring Tasks", "Email to Task", "Auto Archive",
                   "Smart Reminders", "Webhook Connector", "Template Library", "Bulk Actions"],
    "Reports": ["Weekly Digest", "Burndown Charts", "Time Reports", "Workload View",
                "Export to CSV", "Custom Dashboards", "Goal Progress", "Team Insights"],
    "Themes": ["Dark Mode Pro", "Minimal Light", "High Contrast", "Ocean Theme",
               "Forest Theme", "Sunset Theme", "Custom Icons", "Compact Layout"],
}


def build_products():
    random.seed(SEED)
    products = []
    number = 1
    for category, names in CATALOGUE.items():
        for name in names:
            roll = random.random()
            if roll < 0.10:
                stock = 0                      # out of stock
            elif roll < 0.30:
                stock = random.randint(1, 5)   # low stock
            else:
                stock = random.randint(6, 120)  # in stock
            products.append({
                "id": f"p{number:03d}",
                "name": name,
                "category": category,
                "price": round(random.randint(4, 129) + 0.99, 2),
                "stock": stock,
                "image": f"https://picsum.photos/seed/taskflow-{number}/400/300",
            })
            number += 1
    random.shuffle(products)  # mix categories so the grid is not sorted
    return products


def main():
    products = build_products()
    out = Path(__file__).resolve().parent.parent / "assets" / "data" / "products.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(products, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {len(products)} products to {out}")


if __name__ == "__main__":
    main()
