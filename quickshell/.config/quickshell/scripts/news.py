#!/usr/bin/env python3
"""Reads RSS and Atom feeds and prints their headlines as JSON.

news.py URL...  ->  {"feeds": [{url, title, problem}], "items": [{feed, title, link, time}]}
"""
import calendar
import html
import json
import re
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime

PER_FEED = 20
MAX_BYTES = 5_000_000


def name(element):
    return element.tag.rsplit("}", 1)[-1].lower() if isinstance(element.tag, str) else ""


def child(element, *names):
    for wanted in names:
        for part in element:
            if name(part) == wanted:
                return part
    return None


def text(element):
    if element is None:
        return ""
    plain = re.sub(r"<[^>]*>", "", html.unescape("".join(element.itertext())))
    return re.sub(r"\s+", " ", html.unescape(plain)).strip()


def link(entry):
    for part in entry:
        if name(part) == "link" and part.get("rel", "alternate") == "alternate":
            address = (part.get("href") or part.text or "").strip()
            if re.match(r"https?://\S+$", address):
                return address
    return ""


def when(entry):
    written = text(child(entry, "pubdate", "published", "updated", "date"))
    try:
        date = parsedate_to_datetime(written)
    except (TypeError, ValueError):
        try:
            date = datetime.fromisoformat(written)
        except ValueError:
            return 0
    if date.tzinfo is None:
        date = date.replace(tzinfo=timezone.utc)
    # Some sites date their articles in the future
    return min(calendar.timegm(date.utctimetuple()), int(time.time()))


def read(url):
    feed = {"url": url, "title": "", "problem": ""}
    if not re.match(r"https?://\S+$", url):
        feed["problem"] = "An address starts with https://"
        return feed, []
    try:
        request = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(request, timeout=15) as answer:
            data = answer.read(MAX_BYTES + 1)
        if len(data) > MAX_BYTES:
            raise ValueError("too large")
    except Exception:
        feed["problem"] = "The site did not answer"
        return feed, []
    try:
        root = ET.fromstring(data.strip())
    except (ET.ParseError, ValueError, LookupError):
        feed["problem"] = "This address is not a news feed"
        return feed, []
    entries = [e for e in root.iter() if name(e) in ("item", "entry")]
    channel = child(root, "channel")
    feed["title"] = text(child(channel if channel is not None else root, "title"))
    items = []
    for entry in entries:
        item = {"feed": url, "title": text(child(entry, "title")), "link": link(entry), "time": when(entry)}
        if item["title"] and item["link"]:
            items.append(item)
    if not items:
        feed["problem"] = "This address has no headlines"
    items.sort(key=lambda i: -i["time"])
    return feed, items[:PER_FEED]


def main():
    urls = sys.argv[1:]
    with ThreadPoolExecutor(max_workers=8) as pool:
        results = list(pool.map(read, urls))
    seen = set()
    items = []
    for item in sorted((i for _, found in results for i in found), key=lambda i: -i["time"]):
        if item["link"] not in seen:
            seen.add(item["link"])
            items.append(item)
    json.dump({"feeds": [feed for feed, _ in results], "items": items}, sys.stdout)


main()
