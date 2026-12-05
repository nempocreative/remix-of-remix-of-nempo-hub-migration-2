// Owner request: a WhatsApp popup for Home Service on the GGS site — a cute floating chat bubble
// (smiling mascot + unread badge) that opens a chat-style invitation card: typing dots first, then
// the message, then a green button (shared order form → WhatsApp) and a link to /home-service.
// Shown on every visitor page, never on the admin page (that page is a separate route outside this app).
// Runs after patch-order-form.mjs, which provides openGgsOrder.
// Usage: node patch-popup-wa-home-service.mjs <ggs-visit app dir>
import fs from "node:fs";
import path from "node:path";
const app = process.argv[2];
fs.copyFileSync(new URL("./ggs-home-service-wa-popup.tsx", import.meta.url), path.join(app, "src/ggs-home-service-wa-popup.tsx"));

const file = path.join(app, "src/App.tsx");
let s = fs.readFileSync(file, "utf8");
const swap = (from, to) => {
  if (!s.includes(from)) throw new Error(`patch-popup-wa-home-service: not found: ${from.slice(0, 70)}`);
  s = s.replace(from, to);
};

swap("import { GgsOrderSheet, openGgsOrder } from './ggs-order-sheet';\n",
  "import { GgsOrderSheet, openGgsOrder } from './ggs-order-sheet';\nimport { GgsHomeServiceWaPopup } from './ggs-home-service-wa-popup';\n");
swap("      <GgsOrderSheet />\n", "      <GgsOrderSheet />\n      <GgsHomeServiceWaPopup />\n");
fs.writeFileSync(file, s);

const css = path.join(app, "src/homepage.css");
const marker = "/* GGS Home Service WhatsApp popup (patch-popup-wa-home-service.mjs) */";
const c = fs.readFileSync(css, "utf8");
if (!c.includes(marker)) fs.writeFileSync(css, c + `
${marker}
.ggs-hs-wa { position: fixed; right: 22px; bottom: 22px; z-index: 40; display: flex; flex-direction: column; align-items: flex-end; }
/* The bubble is a little pink chat bubble with a smiling face, a lime WhatsApp badge and one unread dot. */
.ggs-hs-wa__bubble { position: relative; display: grid; width: 64px; height: 56px; place-items: center; border: 0; border-radius: 20px 20px 20px 7px; background: linear-gradient(135deg, #ff2e8b, #e0156f); color: #fff7fa; box-shadow: 0 14px 28px rgb(224 21 111 / 32%); cursor: pointer; animation: ggs-hs-wa-wiggle 3.4s ease-in-out infinite; transition: transform .2s; }
.ggs-hs-wa__bubble:hover { transform: translateY(-3px) scale(1.05); }
.ggs-hs-wa__bubble::before { position: absolute; inset: -4px; border-radius: 24px; border: 2px solid rgb(255 46 139 / 40%); content: ''; animation: ggs-hs-wa-pulse 2.6s ease-out infinite; }
.ggs-hs-wa__face { display: grid; place-items: center; }
.ggs-hs-wa__badge { position: absolute; right: -6px; bottom: -6px; display: grid; width: 24px; height: 24px; place-items: center; border-radius: 50%; background: #b8f03a; color: #141418; box-shadow: 0 0 0 3px #fff7fa; }
.ggs-hs-wa__count { position: absolute; top: -7px; right: -3px; display: grid; min-width: 19px; height: 19px; place-items: center; border-radius: 10px; background: #fff7fa; color: #e0156f; font-size: 11px; font-weight: 800; box-shadow: 0 2px 8px rgb(224 21 111 / 28%); }
/* The card reads like a real chat: typing dots, then the message with a tail. */
.ggs-hs-wa__card { position: relative; width: min(330px, calc(100vw - 36px)); overflow: hidden; border: 1px solid var(--clearer-line); border-radius: 22px; background: var(--clearer-paper); box-shadow: 0 24px 54px rgb(224 21 111 / 22%); animation: ggs-hs-wa-in .36s cubic-bezier(.34, 1.56, .64, 1) both; }
.ggs-hs-wa__head { position: relative; display: flex; align-items: center; gap: 10px; padding: 12px 10px 12px 14px; background: linear-gradient(120deg, #e0156f, #ff2e8b); color: #fff7fa; }
.ggs-hs-wa__mark { display: grid; width: 38px; height: 38px; flex: none; place-items: center; border-radius: 50%; background: rgb(255 247 250 / 18%); animation: ggs-hs-wa-bob 2.8s ease-in-out infinite; }
.ggs-hs-wa__who { display: grid; min-width: 0; flex: 1; gap: 2px; }
.ggs-hs-wa__who strong { font-size: 14px; font-weight: 800; letter-spacing: .01em; }
.ggs-hs-wa__who span { display: flex; align-items: center; gap: 6px; font-size: 11px; color: rgb(255 247 250 / 88%); }
.ggs-hs-wa__who i { width: 7px; height: 7px; flex: none; border-radius: 50%; background: #b8f03a; }
.ggs-hs-wa__close { display: grid; width: 30px; height: 30px; flex: none; place-items: center; border: 0; border-radius: 50%; background: transparent; color: #fff7fa; font-size: 22px; line-height: 1; cursor: pointer; }
.ggs-hs-wa__close:hover { background: rgb(255 247 250 / 16%); }
.ggs-hs-wa__body { padding: 14px; }
.ggs-hs-wa__thread { display: grid; }
.ggs-hs-wa__say { position: relative; margin: 0; padding: 12px 14px; border: 1px solid #f6d3e3; border-radius: 16px 16px 16px 5px; background: #fff0f6; color: var(--clearer-ink); font-size: 14px; line-height: 1.65; animation: ggs-hs-wa-msg .3s ease-out both; }
.ggs-hs-wa__say strong { font-weight: 800; }
.ggs-hs-wa__time { margin: 6px 2px 0; color: var(--clearer-muted); font-size: 11px; text-align: right; }
.ggs-hs-wa__dots { display: inline-flex; gap: 5px; align-items: center; margin: 0; padding: 14px 16px; border: 1px solid #f6d3e3; border-radius: 16px 16px 16px 5px; background: #fff0f6; }
.ggs-hs-wa__dots i { width: 7px; height: 7px; border-radius: 50%; background: #ff9cc7; animation: ggs-hs-wa-dot 1.1s ease-in-out infinite; }
.ggs-hs-wa__dots i:nth-child(2) { animation-delay: .15s; }
.ggs-hs-wa__dots i:nth-child(3) { animation-delay: .3s; }
.ggs-hs-wa__cta { display: flex; width: 100%; min-height: 48px; align-items: center; justify-content: center; gap: 9px; margin-top: 12px; border: 0; border-radius: 999px; background: linear-gradient(135deg, #ff2e8b, #e0156f); color: #fff7fa; font-size: 15px; font-weight: 800; box-shadow: 0 10px 22px rgb(224 21 111 / 28%); cursor: pointer; transition: transform .2s, box-shadow .2s; }
.ggs-hs-wa__cta:hover { transform: translateY(-2px); box-shadow: 0 14px 26px rgb(224 21 111 / 34%); }
.ggs-hs-wa__link { display: flex; margin-top: 10px; align-items: center; justify-content: center; gap: 6px; border: 1px solid var(--clearer-line); border-radius: 999px; padding: 10px 12px; color: var(--clearer-muted); font-size: 13px; font-weight: 700; text-decoration: none; transition: border-color .2s, color .2s; }
.ggs-hs-wa__link:hover { color: var(--clearer-accent); border-color: var(--clearer-accent); }
@keyframes ggs-hs-wa-pulse { 0% { transform: scale(1); opacity: .8; } 70% { transform: scale(1.35); opacity: 0; } 100% { transform: scale(1.35); opacity: 0; } }
@keyframes ggs-hs-wa-in { from { opacity: 0; transform: translateY(18px) scale(.9); } to { opacity: 1; transform: none; } }
@keyframes ggs-hs-wa-msg { from { opacity: 0; transform: translateY(8px); } to { opacity: 1; transform: none; } }
@keyframes ggs-hs-wa-wiggle { 0%, 72%, 100% { transform: rotate(0deg); } 78% { transform: rotate(-7deg); } 84% { transform: rotate(6deg); } 90% { transform: rotate(-3deg); } }
@keyframes ggs-hs-wa-bob { 0%, 100% { transform: translateY(0); } 50% { transform: translateY(-3px); } }
@keyframes ggs-hs-wa-dot { 0%, 60%, 100% { transform: translateY(0); opacity: .55; } 30% { transform: translateY(-5px); opacity: 1; } }
@media (max-width: 680px), (max-width: 1180px) and (orientation: portrait) {
  .ggs-hs-wa { right: 14px; bottom: calc(84px + env(safe-area-inset-bottom, 0px)); }
  .ggs-hs-wa__card { width: min(320px, calc(100vw - 28px)); }
}
@media (prefers-reduced-motion: reduce) {
  .ggs-hs-wa__bubble, .ggs-hs-wa__bubble::before, .ggs-hs-wa__card, .ggs-hs-wa__say,
  .ggs-hs-wa__mark, .ggs-hs-wa__dots i { animation: none; }
  .ggs-hs-wa__bubble:hover, .ggs-hs-wa__cta:hover { transform: none; }
}
`);
console.log("GGS Home Service WhatsApp popup added");
