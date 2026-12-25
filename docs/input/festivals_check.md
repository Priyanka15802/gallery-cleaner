# C2 Festival dates: outside check

Date: 25 December 2026

File checked: `packages/engine/assets/rules/festival_dates.csv`, rows for 2025, 2026, 2027 and 2028 (2023 and 2024 were out of scope).
Differences are in `festivals.csv` in this folder.

## Result

- **Dates checked:** 156. That is every 2025–2028 row: 38 festival keys × 4 years, plus the second navratri row (Chaitra and Sharad) each year. For spans I checked the start date. The end follows from the span length in `make_festival_dates.py`.
- **Dates that differ:** 16 (listed in `festivals.csv`).
  - **6 look wrong.** Both outside sources agree with each other and not with us:
    - holi 2026 (should start 4 Mar)
    - holi 2027 (should start 22 Mar)
    - navratri (Chaitra) 2026 (should start 19 Mar)
    - navratri (Chaitra) 2027 (should start 7 Apr)
    - durga-puja 2026 (Maha Saptami is 18 Oct)
    - eid-al-adha 2026 (India kept 28 May; the central government moved the holiday)
  - **2 depend on a definition:** bihu 2026 and 2027. Both sources give Bahag Bihu on 15 Apr. Our 7-day span starts on the eve (Goru Bihu, 14 Apr), so the window already covers the main day.
  - **8 are cases where the sources disagree with each other** (or only one source names the day):
    - makar-sankranti 2027
    - chhath 2025
    - baisakhi 2025
    - vishu 2025
    - vishu 2028
    - bihu 2025
    - bihu 2028
    - guru-nanak-jayanti 2028

  Each row's note says which day I recommend.
- Every other date matched both sources. The fixed and rule-based days all match too: New Year, Republic Day, Women's Day, Independence Day, Teachers' Day, Christmas, Easter, Mother's Day, Father's Day and Friendship Day.

## How I checked

1. I read `tool/make_festival_dates.py` and `festivals.csv` to see what each key's start means:
   - holi starts on the colours day.
   - durga-puja starts on Maha Saptami and runs 4 days.
   - navratri has two rows a year: Chaitra (first day of Chaitra) and Sharad (Ashwin Pratipada), 9 days each.
   - chhath starts on Shashthi and runs 2 days.
   - onam is Thiruvonam plus 1 day.
   - bihu is 7 days from Goru Bihu.
   - janmashtami uses the Vaishnava date.
   - eid starts on the day India keeps it and runs 3 days.
2. For each year I read the pages themselves, not search snippets.
3. A date counts as "matches" only when both outside sources give the same day as our start.
4. The file's own sources do not count: the Python `holidays` package and the ephem calculation.
5. timeanddate.com and drikpanchang.com refused the plain page fetcher. I read them in a cloud browser instead. Astrosage refused its 2028 page, so I used other sites for 2028.

## Sources and what each covered

| Source | Covered |
|---|---|
| timeanddate.com, India, "All holidays/observances/religious events" view: https://www.timeanddate.com/holidays/india/2025?hol=137433403 (and the same for 2026, 2027, 2028) | Almost everything for 2025–2027: Lohri, Sankranti, Pongal, Shivaratri, Holi, Ugadi/Gudi Padwa, Chaitra Sukhladi, Ram Navami, Mahavir Jayanti, Vaisakhi, Vishu, Bahag Bihu, Easter, both Eids, Buddha Purnima, Mother's/Father's/Friendship Day, Raksha Bandhan, Janmashtami, Ganesh Chaturthi, Onam, Sharad Navratri, Durga Puja (first day and Maha Saptami), Dussehra, Karwa Chauth, Diwali, Bhai Duj, Chhath, Guru Nanak Jayanti, New Year, Republic Day, Independence Day, Christmas. The 2028 page has fewer entries: no Lohri, Vaisakhi, Vishu, Bihu, Buddha Purnima, Guru Nanak Jayanti or Maha Saptami. It never lists Dhanteras, Chaitra Navratri, Women's Day or Teachers' Day. For 2025–2027 it largely follows the central government's lists, so it is not fully independent of them. |
| Drik Panchang yearly festival page, New Delhi: https://www.drikpanchang.com/calendars/hindu/hinducalendar.html?year=2025 (and 2026, 2027, 2028) | All the Hindu lunar and solar festivals for all four years, including Chaitra Navratri, Dhanteras, Durga Ashtami/Navami, Chhath, Kartika Purnima and Mesha Sankranti |
| Drik Panchang monthly pages, New Delhi: https://www.drikpanchang.com/festivals/month/festivals-april.html?year=2025, the same for 2028, https://www.drikpanchang.com/festivals/month/festivals-january.html?year=2028, https://www.drikpanchang.com/festivals/month/festivals-november.html?year=2028 | Baisakhi, Vishu Kani, Pohela Boishakh and Mahavir Jayanti (2025, 2028); Lohri 2028 (listed as "day before Makara Sankranti"); Guru Nanak Jayanti 2028 |
| Government of India, DoPT holiday list for 2027 (O.M. 12/2/2023-JCA, 16 July 2026), Department of Posts copy: https://utilities.cept.gov.in/dop/pdfbind.ashx?id=15435 | Gazetted and restricted holidays for 2027 |
| DoPT list for 2026 as circulated by CGEWCC Dehradun: https://dfe.gov.in/uploads/documents/list-of-gazetted-holidays-2026.pdf | Gazetted holidays for 2026 (Holi, Id-ul-Fitr, Ram Navami, Mahavir Jayanti, Bakrid as first set, Janmashtami, Dussehra, Diwali, Guru Nanak's Birthday, Christmas) |
| News report of DoPT's 22 May 2026 memorandum moving Bakrid to 28 May: https://www.peoplematters.in/amp/news/business/bakrid-2026-holiday-moved-from-may-27-to-may-28-says-centre-49897 | Eid al-Adha 2026 |
| Government of NCT of Delhi, gazetted and restricted holidays 2025: https://nhmc.delhi.gov.in/sites/default/files/nhmc/supporting-docs/gnctd_gh_rh_list_2025.pdf | All 2025 gazetted and restricted holidays. I used it to confirm 2025 Eids, Holi, Vaisakhi/Vishu, Bahag Bihu, Saptami and Chhath. |
| Astrosage, Hindu holidays 2027 (New Delhi): https://www.astrosage.com/2027/amp/hindu-holidays-2027.asp | 2027: Lohri, Sankranti, Pongal and the main lunar festivals; Dhanteras 2027 |
| calendarlabs Hindu holidays: https://www.calendarlabs.com/holidays/hindu/2025, /2026, /2028 | Dhanteras 2025, 2026 and 2028; Vaisakhi/Vishu/Bihu 2025, 2026 and 2028; Chhath 2025. It is a weaker source: several of its 2025 dates are a day off. I used it only where nothing better was available. |
| calendardate.com, India 2028: https://www.calendardate.com/in_year2028_holidays.php | Buddha Purnima, Baisakhi and Guru Nanak Jayanti 2028. It is a weak source: several of its 2028 dates are a day early. |
| Department of Adult Education, Ministry of Education: https://dae.education.gov.in/important-days.html | Teachers' Day, 5 September |
| UN WomenWatch: https://www.un.org/womenwatch/feature/iwd | International Women's Day, 8 March |
| Arithmetic (own script, not the repository's) | Easter, using the Meeus/Jones/Butcher method; the Mother's Day, Father's Day and Friendship Day weekday rules; the fixed Gregorian dates. Every one matched timeanddate and the file. |

The astrosage, calendarlabs, calendardate, government PDFs and news pages were read through a page fetcher that summarises the page. The timeanddate and Drik pages were read directly in a browser.

## Could not check with two independent sources

- **lohri 2028:** only Drik names it (14 Jan, "day before Makara Sankranti"). Our date matches it, and also timeanddate's Makar Sankranti (15 Jan) minus one day.
- **lohri 2025, 2026, 2027:** Drik's year pages list Makar Sankranti but not Lohri. For these years the second source is Drik's own rule (the day before Sankranti) applied to its Sankranti date. Against that:
  - 2025 and 2026: timeanddate gives 13 Jan.
  - 2027: astrosage gives 14 Jan.

  All match ours.
- **eid-al-fitr 2028 and eid-al-adha 2028:** only timeanddate (27 Feb and 6 May, both marked tentative). They match ours. No government list exists yet, and the real dates depend on the moon sighting.
- **eid-al-fitr 2027 and eid-al-adha 2027:** timeanddate and the 2027 government list agree with ours (10 Mar, 17 May), but both say the dates are tentative and may move with the moon sighting.
- **bihu 2028:** only calendarlabs names Bihu (14 Apr). timeanddate has no entry, and Drik lists none (Pohela Boishakh 14 Apr).
- **durga-puja 2028:** neither main source names Maha Saptami directly.
  - timeanddate gives the first day of Durga Puja as 24 Sep. In 2025–2027 that was always the day before Saptami.
  - Drik gives Ashtami and Navami on 26 Sep.

  Both point to Saptami on 25 Sep, the same as ours, but this is inferred.
- **guru-nanak-jayanti 2028:** the two sources disagree (Drik 2 Nov, calendardate 1 Nov). timeanddate has no 2028 entry.
- **womens-day and teachers-day (all years):** one web source each, plus the fixed date. The brief allows this for fixed days.
