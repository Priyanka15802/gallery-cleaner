# The camera on the store pictures (B70)

The owner chose this look on 30 December 2026: golden like the icon, dark letters, forwards that fly into the camera's lens and one clean photo that comes out.

- `first.png` is on the first screenshot, `wide.png` on the wide picture of Google Play. Both have no background and no words of ours. `apps/app/tool/store_pictures.dart` puts the gold, the captions and the app's screens to them, for every language and size.
- The camera is the icon's own: `scene.html` and `photo.js` are copies from `brand/icons/source`, with the cards added. After a change to the icon, copy that change here too.
- `scenes.mjs` says where each card is, `cards.mjs` draws the cards. No religious sign, no person, no other app.
- `bash store/look/make.sh` draws both again. That is needed only when the camera or the cards change. After a changed screen or word, `store/make.sh` is enough.
