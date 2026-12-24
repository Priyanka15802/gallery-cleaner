# Problems found in Track A's folders

One line each: the date, where it is, and what a person would see. Track A checks each report, fixes the ones that are right, and ticks them.

- [ ] 25 Dec 2026, text reading (a warning, nothing is wrong yet): the privacy page says the app reports nothing to anyone. Google's ML Kit sends usage figures to Google where it has internet (developers.google.com/ml-kit/android-data-disclosure and ios-data-disclosure). On iPhone, please use Apple's own Vision instead, or the page would be untrue.
- [ ] 25 Dec 2026, `restoreFromBin` (a warning, nothing is wrong yet): the app remembers the ids it moved and asks for all of them. Some may be gone, because the phone deleted them after 30 days or another app brought them back. Please put those in `failedIds` and still restore the rest.
