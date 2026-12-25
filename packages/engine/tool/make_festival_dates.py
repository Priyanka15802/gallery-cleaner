#!/usr/bin/env python3
"""Writes assets/rules/festival_dates.csv, 2023 to 2028.

Every date comes from two sources that do not share data:
  1. the `holidays` package's calendar for India, or the festival's own rule
     (fixed day, or "second Sunday of May");
  2. a calculation: the moon and the sun at Delhi (`ephem`), the tabular
     Islamic calendar (`hijridate`), or Python's own Easter and weekday sums.
CORRECTIONS holds the few days that two public calendars place differently.
The script stops when the two are more than one day apart. The rules look at a
window of several days, so a festival kept a day apart in two states is fine.

    pip install holidays ephem hijridate python-dateutil
    python3 tool/make_festival_dates.py
"""
import csv
import math
import sys
from datetime import date, datetime, timedelta
from pathlib import Path

import ephem
import holidays
from dateutil.easter import easter
from hijridate import Hijri

YEARS = range(2023, 2029)
OUT = Path(__file__).parent.parent / "assets/rules/festival_dates.csv"


# ---- Source 1 ---------------------------------------------------------------
calendar: dict[str, set[date]] = {}
for sub in [None, *holidays.India.subdivisions]:
    listed = holidays.India(
        years=YEARS, subdiv=sub, language="en_IN",
        categories=holidays.India.supported_categories,
    )
    for day, names in listed.items():
        for name in names.split("; "):
            calendar.setdefault(name.replace(" (estimated)", ""), set()).add(day)


# ---- Source 2: sun and moon -------------------------------------------------
def longitudes(when: datetime) -> tuple[float, float]:
    """Sidereal longitudes (Lahiri) of the sun and the moon; `when` is UTC."""
    at = ephem.Date(when)
    drift = 23.85 + (when.year + when.month / 12 - 2000) * 0.01397
    result = []
    for body in (ephem.Sun(at), ephem.Moon(at)):
        lon = math.degrees(ephem.Ecliptic(ephem.Equatorial(body.g_ra, body.g_dec, epoch=at), epoch=at).lon)
        result.append((lon - drift) % 360)
    return result[0], result[1]


def tithi(when: datetime) -> int:
    sun, moon = longitudes(when)
    return int(((moon - sun) % 360) // 12) + 1


def india(day: date, hour: float) -> datetime:
    return datetime(day.year, day.month, day.day) + timedelta(hours=hour - 5.5)


def lunar_months() -> dict[tuple[int, int], tuple[datetime, datetime]]:
    """(year, month) to its two new moons. Month 1 is Chaitra. Extra months are skipped."""
    moons = []
    at = ephem.Date("2022/12/1")
    while at < ephem.Date("2029/3/1"):
        at = ephem.next_new_moon(at)
        moons.append(at.datetime())
        at = ephem.Date(at + 1)
    months = {}
    for start, end in zip(moons, moons[1:]):
        sign, following = (int(longitudes(m)[0] // 30) for m in (start, end))
        if sign != following:
            months[((start + timedelta(days=15)).year, (sign + 1) % 12 + 1)] = (start, end)
    return months


MONTHS = lunar_months()


def lunar(year: int, month: int, wanted: int, hour: float, shift: int = 0) -> date:
    start, end = MONTHS[(year, month)]
    day = start.date() - timedelta(days=1)
    best = None
    while day <= end.date() + timedelta(days=1):
        when = india(day, hour)
        if start <= when <= end:
            here = tithi(when)
            if here == wanted:
                return day + timedelta(days=shift)
            if here == wanted + 1 and best is None:
                best = day - timedelta(days=1)  # began and ended between two checks
        day += timedelta(days=1)
    assert best, (year, month, wanted)
    return best + timedelta(days=shift)


def sun_enters(year: int, sign: int, month: int) -> date:
    day = date(year, month, 5)
    while int(longitudes(india(day, 18))[0] // 30) != sign:
        day += timedelta(days=1)
    return day


def onam(year: int) -> date:
    # The star can come twice in the month of Chingam. The later one counts.
    found = None
    for offset in range(40):
        day = date(year, 8, 14) + timedelta(days=offset)
        sun, moon = longitudes(india(day, 12))
        if 120 <= sun < 150 and 280 <= moon < 293.34:
            found = day
    assert found, year
    return found


def sunday(year: int, month: int, nth: int) -> date:
    first = date(year, month, 1)
    return first + timedelta(days=(6 - first.weekday()) % 7 + 7 * (nth - 1))


def eid(year: int, month: int, day: int) -> date:
    for h in range(year - 580, year - 577):
        found = Hijri(h, month, day).to_gregorian()
        if found.year == year:
            return date(*found.datetuple()) + timedelta(days=1)  # India sees the moon a day later
    raise AssertionError(year)


# slug: (names in source 1 or a rule, calculation, days it lasts, second source)
MOON, SUN = "calculated: moon at Delhi", "calculated: sun at Delhi"
TABLE = "calculated: Umm al-Qura plus one day"
RULE = "calculated: weekday rule"
FESTIVALS = {
    "makar-sankranti": (["Makar Sankranti"], lambda y: sun_enters(y, 9, 1), 1, SUN),
    "pongal": (["Pongal"], lambda y: sun_enters(y, 9, 1), 3, SUN),
    "lohri": (["Lohri"], lambda y: sun_enters(y, 9, 1) - timedelta(days=1), 1, SUN),
    "maha-shivaratri": (["Maha Shivaratri"], lambda y: lunar(y, 11, 29, 24), 1, MOON),
    "holi": (["Holi"], lambda y: lunar(y, 12, 15, 18.5, 1), 2, MOON),
    "ugadi": (["Gudi Padwa"], lambda y: lunar(y, 1, 1, 6), 1, MOON),
    "gudi-padwa": (["Gudi Padwa"], lambda y: lunar(y, 1, 1, 6), 1, MOON),
    "ram-navami": (["Ram Navami"], lambda y: lunar(y, 1, 9, 12.3), 1, MOON),
    "eid-al-fitr": (["Id-ul-Fitr"], lambda y: eid(y, 10, 1), 3, TABLE),
    "eid-al-adha": (["Id-ul-Zuha (Bakrid)"], lambda y: eid(y, 12, 10), 3, TABLE),
    "baisakhi": (["Baisakhi"], lambda y: sun_enters(y, 0, 4), 1, SUN),
    "vishu": (["Meshadi (Tamil New Year's Day)"], lambda y: sun_enters(y, 0, 4), 1, SUN),
    "bihu": (["Bohag Bihu"], lambda y: sun_enters(y, 0, 4), 7, SUN),
    "easter": (["Easter Sunday"], easter, 1, "calculated: Easter rule"),
    "buddha-purnima": (["Buddha Purnima"], lambda y: lunar(y, 2, 15, 6), 1, MOON),
    "mahavir-jayanti": (["Mahavir Jayanti"], lambda y: lunar(y, 1, 13, 6), 1, MOON),
    "raksha-bandhan": (["Raksha Bandhan"], lambda y: lunar(y, 5, 15, 8), 1, MOON),
    "janmashtami": (["Janmashtami (Vaishnava)"], lambda y: lunar(y, 5, 23, 24), 1, MOON),
    "ganesh-chaturthi": (["Ganesh Chaturthi"], lambda y: lunar(y, 6, 4, 12.3), 10, MOON),
    "onam": (["Onam"], onam, 2, MOON),
    "navratri": (["Sharad Navratri", "Gudi Padwa"], lambda y: lunar(y, 7, 1, 6), 9, MOON),
    "durga-puja": (["Mahasaptami"], lambda y: lunar(y, 7, 7, 8), 4, MOON),
    "dussehra": (["Dussehra"], lambda y: lunar(y, 7, 10, 14), 1, MOON),
    "karwa-chauth": (["Karwa Chouth"], lambda y: lunar(y, 7, 19, 20), 1, MOON),
    "dhanteras": ([], lambda y: lunar(y, 7, 28, 19), 1, MOON),
    "diwali": (["Diwali (Deepavali)"], lambda y: lunar(y, 7, 30, 18.5), 2, MOON),
    "bhai-dooj": (["Bhai Duj"], lambda y: lunar(y, 8, 2, 14), 1, MOON),
    "chhath": (["Chhath Puja"], lambda y: lunar(y, 8, 6, 17), 2, MOON),
    "guru-nanak-jayanti": (["Guru Nanak's Jayanti"], lambda y: lunar(y, 8, 15, 6), 1, MOON),
    # The pages in brackets give the same rule, and the same dates for the years they list.
    "mothers-day": ("rule: second Sunday of May (publicholidays.in)", lambda y: sunday(y, 5, 2), 1, RULE),
    "fathers-day": ("rule: third Sunday of June (publicholidays.in)", lambda y: sunday(y, 6, 3), 1, RULE),
    "friendship-day": ("rule: first Sunday of August (timeanddate.com)", lambda y: sunday(y, 8, 1), 1, RULE),
}
FIXED = {
    "new-year": (1, 1, "New Year's Day"),
    "republic-day": (1, 26, "Republic Day"),
    "womens-day": (3, 8, "International Women's Day"),
    "independence-day": (8, 15, "Independence Day"),
    "teachers-day": (9, 5, "Teachers' Day"),
    "christmas": (12, 25, "Christmas"),
}

# Where the package is a day off. Both pages named here give this first day.
# Checked on 25 December 2026, see docs/input/festivals_check.md.
TIME, DRIK = "timeanddate.com", "drikpanchang.com"
CORRECTIONS = {
    ("holi", 2026): (date(2026, 3, 4), TIME, DRIK),
    ("holi", 2027): (date(2027, 3, 22), TIME, DRIK),
    ("durga-puja", 2026): (date(2026, 10, 18), TIME, DRIK),
    ("eid-al-adha", 2026): (date(2026, 5, 28), TIME, "DoPT memorandum of 22 May 2026"),
    # The evening offering, as in the other years. The package has the morning after.
    ("chhath", 2025): (date(2025, 10, 27), DRIK, "calendarlabs.com"),
}

rows, problems = [], []
for slug, (names, calculate, days, second) in FESTIVALS.items():
    for year in YEARS:
        computed = calculate(year)
        first = "holidays (PyPI), India"
        if isinstance(names, str):
            listed, first = [computed], names
        elif slug == "dhanteras":
            # Not in the package. Two days before its Diwali, or one when a tithi is skipped.
            diwali = min(d for d in calendar["Diwali (Deepavali)"] if d.year == year)
            listed, first = [diwali - timedelta(days=2)], first + ": Diwali minus two days"
        else:
            listed = [min(d for d in calendar[n] if d.year == year) for n in names]
        corrected = CORRECTIONS.get((slug, year))
        if corrected:
            listed[0], first, checked = corrected
        gap = abs((listed[0] - computed).days)
        if gap > 1:
            problems.append(f"{slug} {year}: {listed[0]} against {computed}")
        note = "" if gap == 0 else f"{'our calculation' if corrected else 'second source'} says {computed}"
        for start in listed:
            is_first = start == listed[0]
            rows.append([slug, start, start + timedelta(days=days - 1), first,
                         (checked if corrected else second) if is_first else "calculated: first day of Chaitra, as gudi-padwa",
                         note if is_first else ""])
for slug, (month, day, name) in FIXED.items():
    for year in YEARS:
        known = any(d == date(year, month, day) for d in calendar.get(name, ()))
        rows.append([slug, date(year, month, day), date(year, month, day),
                     "fixed date" if known else "dae.education.gov.in, important days",
                     "holidays (PyPI), India" if known else "calendarr.com/india", ""])

if problems:
    sys.exit("Sources disagree:\n" + "\n".join(problems))
rows.sort(key=lambda r: (r[0], r[1]))
with OUT.open("w", newline="") as f:
    writer = csv.writer(f, lineterminator="\n")
    writer.writerow(["festival", "start", "end", "source_1", "source_2", "note"])
    writer.writerows(rows)
print(len(rows), "rows,", sum(1 for r in rows if r[5]), "with a one-day difference")
