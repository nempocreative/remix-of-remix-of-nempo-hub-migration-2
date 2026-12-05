// Applies the owner's "Glow & Go" look (hot pink + lime accent, bold modern headings) to the GGS visitor app.
// Men's price list keeps its own dark gold theme (separate stylesheet).
import fs from "node:fs";
import path from "node:path";
const app = process.argv[2];
const css = (f) => path.join(app, "src", f);
const swap = {
  "#c2185b": "#ff2e8b", "#9e1248": "#e0156f", "#923d36": "#ff2e8b", "#762f2a": "#d81b72",
  "#e4a69b": "#ff9cc7", "#ed85aa": "#ff7ab6", "#fff8ed": "#fff5fa", "#f8f5ee": "#fdf6fa",
  "#f2eee5": "#fbeef5", "#302d27": "#1a1a1f", "#262520": "#141418",
};
for (const f of ["index.css", "homepage.css"]) {
  const p = css(f);
  if (!fs.existsSync(p)) continue;
  let s = fs.readFileSync(p, "utf8");
  for (const [a, b] of Object.entries(swap)) s = s.replace(new RegExp(a, "gi"), b);
  s = s.replace(/'Cormorant Garamond', serif/g, "'Montserrat', 'DM Sans', sans-serif");
  if (f === "index.css") {
    s = s.replace(/--primary: [^;]+;/g, "--primary: 332 100% 59%;")
      .replace(/--ring: [^;]+;/g, "--ring: 332 100% 59%;")
      .replace(/--accent: [^;]+;/g, "--accent: 78 85% 55%;")
      .replace(/--accent-foreground: [^;]+;/g, "--accent-foreground: 330 7% 8%;")
      .replace(/--radius: [^;]+;/g, "--radius: 0.9rem;");
    s += `
/* Glow & Go look (patch-theme.mjs) */
:root { --lime: #b8f03a; }
h1, h2, h3 { font-family: 'Montserrat', 'DM Sans', sans-serif; font-weight: 800; letter-spacing: -0.02em; }
h1 { font-size: clamp(26px, 3.2vw, 36px) !important; line-height: 1.15 !important; }
h2 { font-size: clamp(20px, 2.2vw, 28px) !important; line-height: 1.2 !important; }
h3, h4, .ggs-crew-member-name, .clearer-why-reason-title, .ggs-deal__title, .ggs-hm__name { font-size: clamp(16px, 1.4vw, 19px) !important; line-height: 1.3 !important; }
.ggs-crew-chip strong, .ggs-schedule__day strong, footer strong, .service-followup p { font-size: clamp(15px, 1.3vw, 18px) !important; }
::selection { background: var(--lime); color: #111113; }
`;
  }
  fs.writeFileSync(p, s);
}
const html = path.join(app, "index.html");
let h = fs.readFileSync(html, "utf8");
if (!h.includes("Montserrat")) {
  h = h.replace("</head>", '  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Montserrat:wght@600;700;800&display=swap">\n  </head>');
  fs.writeFileSync(html, h);
}
console.log("theme applied");
