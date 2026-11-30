// Builds the Day 2 session deck: data quality control, preprocessing,
// normalization and handling missing data, for the SEWAA/ACRIFI cGAN workshop.
const path = require("path");
const pptxgen = require("pptxgenjs");
const React = require("react");
const RDS = require("react-dom/server");
const sharp = require("sharp");
const md = require("react-icons/md");

const SKILL = "/root/.claude/skills/synced/65ea901a-ede8-49f5-bb05-c063721695ca_bd07ce12-bc15-492e-aafb-ffd74c1374cb/pptx";
const { applyTheme } = require(path.join(SKILL, "scripts/apply_theme.js"));
const OUT = process.argv[2] || path.join(__dirname, "deck.pptx");
const A = (f) => path.join(__dirname, "assets", f);

const THEME = {
  name: "ICPAC Meteo Rwanda",
  headFontFace: "Calibri",
  bodyFontFace: "Calibri",
  colors: {
    dk1: "13293D", lt1: "FFFFFF", dk2: "0B3A53", lt2: "EEF3F7",
    accent1: "0B6FB8", accent2: "EEB437", accent3: "2E8B3E",
    accent4: "C2412D", accent5: "5B7083", accent6: "A3CB38",
    hlink: "0B6FB8", folHlink: "5B7083",
  },
};
const HEX = THEME.colors;

const pres = new pptxgen();
pres.layout = "LAYOUT_WIDE"; // 13.333 x 7.5 in
pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
pres.author = "Joel Nyongesa";
pres.company = "ICPAC";
pres.title = "Data quality control, preprocessing, normalization and handling missing data";
pres.subject = "SEWAA/ACRIFI training workshop on testing and validation of cGAN models, Kigali";

const C = pres.SchemeColor;
const S = pres.shapes;
const NAVY = C.text2, INK = C.text1, WHITE = C.background1, MIST = C.background2;
const BLUE = C.accent1, GOLD = C.accent2, GREEN = C.accent3, RED = C.accent4, SLATE = C.accent5;

const X0 = 0.6, CW = 12.133, XR = X0 + CW; // content frame
const TOP = 1.5;

// ---------------------------------------------------------------- icons
const ICON = {};
async function icon(name, hex) {
  const key = `${name}-${hex}`;
  if (ICON[key]) return;
  if (!md[name]) throw new Error(`missing icon ${name}`);
  let svg = RDS.renderToStaticMarkup(React.createElement(md[name], { size: 256 }));
  svg = svg.replace(/currentColor/g, `#${hex}`);
  const buf = await sharp(Buffer.from(svg)).resize(256, 256).png().toBuffer();
  ICON[key] = "image/png;base64," + buf.toString("base64");
}

// ---------------------------------------------------------------- helpers
function txt(slide, text, o) {
  slide.addText(text, Object.assign({
    isTextBox: true, margin: 0, fontSize: 14, color: INK, valign: "top", fit: "none",
  }, o));
}
function shadow() {
  return { type: "outer", color: "000000", opacity: 0.12, blur: 6, offset: 2, angle: 90 };
}
function card(slide, x, y, w, h, o = {}) {
  slide.addShape(S.ROUNDED_RECTANGLE, Object.assign({
    x, y, w, h, rectRadius: 0.12, fill: { color: MIST }, line: { type: "none" },
  }, o));
}
function badge(slide, iconName, hex, x, y, d, fill, name) {
  slide.addShape(S.OVAL, { x, y, w: d, h: d, fill: { color: fill }, line: { type: "none" }, objectName: `${name} badge` });
  const p = d * 0.22;
  slide.addImage({ data: ICON[`${iconName}-${hex}`], x: x + p, y: y + p, w: d - 2 * p, h: d - 2 * p, altText: name, objectName: `${name} icon` });
}
function numDot(slide, n, x, y, d, fill, color, size = 16) {
  slide.addText(String(n), {
    shape: S.OVAL, x, y, w: d, h: d, fill: { color: fill }, line: { type: "none" },
    fontSize: size, bold: true, color, align: "center", valign: "middle", margin: 0, objectName: `step ${n}`,
  });
}
function arrow(slide, x1, y, x2, color = SLATE) {
  slide.addShape(S.LINE, { x: x1, y, w: x2 - x1, h: 0, line: { color, width: 1.75, endArrowType: "triangle" } });
}
const bullets = (items, o = {}) => items.map((t, i) => ({
  text: t, options: Object.assign({ bullet: { indent: 14 }, paraSpaceAfter: 6, breakLine: i < items.length - 1 }, o),
}));

// ---------------------------------------------------------------- layouts
const FOOTER = "SEWAA / ACRIFI  ·  Testing and validation of cGAN models  ·  Kigali, 1 December 2026";
const ICPAC_AR = 2283 / 1117, METEO_AR = 680 / 255, ARMS_AR = 366 / 402, SEWAA_AR = 1296 / 956;

pres.defineSlideMaster({
  title: "TITLE",
  background: { color: NAVY },
  objects: [
    { rect: { x: 8.55, y: 0, w: 4.783, h: 7.5, fill: { color: WHITE }, line: { type: "none" } } },
    { image: { path: A("rwanda_coat_of_arms.png"), x: 10.94 - (1.25 * ARMS_AR) / 2, y: 0.6, w: 1.25 * ARMS_AR, h: 1.25, altText: "Republic of Rwanda coat of arms" } },
    { image: { path: A("meteo_rwanda.png"), x: 10.94 - 1.35, y: 2.15, w: 2.7, h: 2.7 / METEO_AR, altText: "Rwanda Meteorology Agency logo" } },
    { image: { path: A("icpac_dark.png"), x: 10.94 - 1.55, y: 3.45, w: 3.1, h: 3.1 / ICPAC_AR, altText: "ICPAC logo" } },
    { image: { path: A("sewaa-final-potrait.png"), x: 10.94 - (1.3 * SEWAA_AR) / 2, y: 5.4, w: 1.3 * SEWAA_AR, h: 1.3, altText: "SEWAA logo" } },
    { placeholder: { options: { name: "kicker", type: "body", x: 0.7, y: 0.7, w: 7.4, h: 0.9, fontSize: 14, bold: true, color: GOLD, valign: "top", align: "left", margin: 0 }, text: "" } },
    { placeholder: { options: { name: "title", type: "title", x: 0.7, y: 1.75, w: 7.4, h: 2.7, fontSize: 36, bold: true, color: WHITE, align: "left", valign: "top", margin: 0 }, text: "" } },
    { placeholder: { options: { name: "subtitle", type: "body", x: 0.7, y: 4.6, w: 7.4, h: 0.8, fontSize: 16, color: MIST, valign: "top", align: "left", margin: 0 }, text: "" } },
    { placeholder: { options: { name: "presenter", type: "body", x: 0.7, y: 5.7, w: 7.4, h: 1.1, fontSize: 14, color: WHITE, valign: "top", align: "left", margin: 0 }, text: "" } },
  ],
});

pres.defineSlideMaster({
  title: "SECTION",
  background: { color: NAVY },
  objects: [
    { image: { path: A("icpac_white.png"), x: 11.33, y: 6.5, w: 1.4, h: 1.4 / ICPAC_AR, altText: "ICPAC logo" } },
    { placeholder: { options: { name: "num", type: "body", x: 0.9, y: 1.85, w: 4, h: 1.2, fontSize: 66, bold: true, color: GOLD, valign: "bottom", align: "left", margin: 0 }, text: "" } },
    { placeholder: { options: { name: "title", type: "title", x: 0.9, y: 3.15, w: 11.5, h: 1.0, fontSize: 40, bold: true, color: WHITE, align: "left", valign: "top", margin: 0 }, text: "" } },
    { placeholder: { options: { name: "body", type: "body", x: 0.9, y: 4.25, w: 11, h: 0.9, fontSize: 20, color: MIST, valign: "top", align: "left", margin: 0 }, text: "" } },
  ],
  slideNumber: { x: 0.9, y: 6.85, w: 0.6, h: 0.3, fontSize: 10, color: MIST },
});

pres.defineSlideMaster({
  title: "CONTENT",
  background: { color: WHITE },
  objects: [
    { text: { text: FOOTER, options: { x: 1.05, y: 6.98, w: 8.5, h: 0.3, fontSize: 10, color: SLATE, margin: 0, valign: "middle" } } },
    { image: { path: A("meteo_rwanda.png"), x: 10.2, y: 6.86, w: 1.2, h: 1.2 / METEO_AR, altText: "Rwanda Meteorology Agency logo" } },
    { image: { path: A("icpac_dark.png"), x: 11.6, y: 6.84, w: 1.13, h: 1.13 / ICPAC_AR, altText: "ICPAC logo" } },
    { placeholder: { options: { name: "title", type: "title", x: X0, y: 0.38, w: 11.6, h: 0.85, fontSize: 34, bold: true, color: NAVY, align: "left", valign: "middle", margin: 0 }, text: "" } },
  ],
  slideNumber: { x: 0.6, y: 6.98, w: 0.4, h: 0.3, fontSize: 10, color: SLATE },
});

function content(section, title) {
  const s = pres.addSlide({ masterName: "CONTENT", sectionTitle: section });
  s.addText(title, { placeholder: "title" });
  return s;
}
function divider(section, num, title, body) {
  pres.addSection({ title: section });
  const s = pres.addSlide({ masterName: "SECTION", sectionTitle: section });
  s.addText(num, { placeholder: "num" });
  s.addText(title, { placeholder: "title" });
  s.addText(body, { placeholder: "body" });
  return s;
}

// ================================================================ slides
async function build() {
  const W = "FFFFFF";
  for (const n of ["MdFactCheck", "MdTransform", "MdStraighten", "MdHelpOutline", "MdCloudDownload", "MdSatelliteAlt",
    "MdTerrain", "MdWaterDrop", "MdThermostat", "MdAir", "MdSensors", "MdWarningAmber", "MdCheckCircle", "MdSchedule",
    "MdFunctions", "MdCode", "MdLayers", "MdInsights", "MdBlock", "MdBatteryAlert", "MdEventBusy", "MdFlood",
    "MdInventory2", "MdLock", "MdSpeed", "MdHistory", "MdPlace", "MdDescription", "MdSchool", "MdCompareArrows",
    "MdStorage", "MdAutoFixHigh", "MdBalance"]) await icon(n, W);
  await icon("MdCheckCircle", HEX.accent6);
  await icon("MdWarningAmber", HEX.dk2);
  await icon("MdEventBusy", HEX.dk2);
  await icon("MdFunctions", HEX.dk2);

  // ------------------------------------------------------------ 1 title
  const OPEN = "Opening";
  pres.addSection({ title: OPEN });
  let s = pres.addSlide({ masterName: "TITLE", sectionTitle: OPEN });
  s.addText("SEWAA / ACRIFI  ·  Training workshop on testing and validation of cGAN models", { placeholder: "kicker" });
  s.addText("Data quality control, preprocessing, normalization and handling missing data", { placeholder: "title" });
  s.addText("Day 2  ·  Tuesday 1 December 2026  ·  10:30–13:00  ·  Onomo Hotel, Kigali", { placeholder: "subtitle" });
  s.addText([
    { text: "Joel Nyongesa", options: { fontSize: 22, bold: true, breakLine: true } },
    { text: "Data Scientist  ·  IGAD Climate Prediction and Applications Centre (ICPAC)", options: { fontSize: 14, color: MIST } },
  ], { placeholder: "presenter" });
  s.addNotes(
    "Welcome and thank Meteo Rwanda for hosting. This session follows the 08:30 review of observational and NWP datasets: " +
    "that session showed WHAT data we have; this one is about making it trustworthy and model-ready. " +
    "Everything shown about the cGAN comes from the SEWAA-forecasts code (24h_accumulations/cGAN/dsrnngan/data.py, forecast_date.py, run_forecast.py) " +
    "and its normalization file FCSTNorm2018.pkl, so participants can find each step in the code during the practical sessions.");

  // ------------------------------------------------------------ 2 agenda
  s = content(OPEN, "Today's session at a glance");
  const agenda = [
    ["10:30", "Why data quality decides forecast quality", "10 min"],
    ["10:40", "Quality control: catching bad data", "30 min"],
    ["11:10", "Preprocessing: one grid, one unit, one clock", "25 min"],
    ["11:35", "Normalization: one common scale", "25 min"],
    ["12:00", "Handling missing data", "25 min"],
    ["12:25", "Hands-on exercises and questions", "35 min"],
  ];
  const colW = CW / 6;
  s.addShape(S.LINE, { x: X0 + 0.25, y: 1.85, w: colW * 5, h: 0, line: { color: "C9D5DE", width: 2 } });
  agenda.forEach(([t, topic, dur], i) => {
    const x = X0 + i * colW;
    numDot(s, i + 1, x, 1.6, 0.5, i === 5 ? GOLD : NAVY, i === 5 ? NAVY : WHITE, 14);
    txt(s, t, { x, y: 2.3, w: colW - 0.2, h: 0.4, fontSize: 18, bold: true, color: NAVY });
    txt(s, topic, { x, y: 2.72, w: colW - 0.25, h: 1.0, fontSize: 15 });
    txt(s, dur, { x, y: 3.75, w: colW - 0.2, h: 0.3, fontSize: 12, color: SLATE });
  });
  txt(s, "By 13:00 you will be able to", { x: X0, y: 4.4, w: 6, h: 0.4, fontSize: 18, bold: true, color: NAVY });
  const outcomes = [
    ["MdFactCheck", "Run integrity, range and consistency checks on IFS files and gauge records"],
    ["MdTransform", "Explain every preprocessing and normalization step the cGAN applies"],
    ["MdHelpOutline", "Choose a defensible way to handle gaps before verification"],
  ];
  const ow = (CW - 0.6) / 3;
  outcomes.forEach(([ic, t], i) => {
    const x = X0 + i * (ow + 0.3);
    card(s, x, 4.95, ow, 1.7, { objectName: `outcome ${i + 1}` });
    badge(s, ic, W, x + 0.25, 5.2, 0.6, BLUE, `outcome ${i + 1}`);
    txt(s, t, { x: x + 1.05, y: 5.2, w: ow - 1.3, h: 1.25, fontSize: 15 });
  });
  s.addNotes(
    "Two and a half hours: about 115 minutes of explanation and discussion, then 35 minutes hands-on. " +
    "Encourage questions throughout; Meteo Rwanda colleagues know their stations better than any model does, " +
    "and the QC thresholds later in the deck should be tuned with that knowledge.");

  // ------------------------------------------------------------ 3 why
  s = content(OPEN, "The cGAN learns whatever the data teaches it");
  txt(s, "The cGAN learns how IFS forecasts relate to observed rain. Feed it wrong data and it learns the wrong relationship, then repeats it in every ensemble member.",
    { x: X0, y: 1.55, w: 5.75, h: 1.9, fontSize: 22, bold: true, color: NAVY });
  [["MdWarningAmber", "Errors in the observed truth are learned as if they were real weather"],
   ["MdBlock", "One corrupt input channel can spoil all 1,000 ensemble members"],
   ["MdFactCheck", "Verification can only be as honest as the observations behind it"]].forEach(([ic, t], i) => {
    const y = 3.7 + i * 0.95;
    badge(s, ic, W, X0, y, 0.55, i === 1 ? RED : BLUE, `why ${i + 1}`);
    txt(s, t, { x: X0 + 0.8, y: y + 0.02, w: 4.95, h: 0.75, fontSize: 16, valign: "middle" });
  });
  const stats = [
    ["26", "input channels", "13 IFS fields × ensemble mean and spread"],
    ["2", "static maps", "elevation and land–sea mask"],
    ["198", "grid cells cover Rwanda", "0.1° cells, about 11 km across"],
    ["1,000", "ensemble members", "generated for every forecast"],
  ];
  const sw = (XR - 6.75 - 0.3) / 2, sh = 2.425;
  stats.forEach(([n, l, sub], i) => {
    const x = 6.75 + (i % 2) * (sw + 0.3), y = 1.55 + Math.floor(i / 2) * (sh + 0.3);
    card(s, x, y, sw, sh, { objectName: `stat ${l}` });
    txt(s, n, { x: x + 0.3, y: y + 0.25, w: sw - 0.6, h: 0.85, fontSize: 48, bold: true, color: BLUE });
    txt(s, l, { x: x + 0.3, y: y + 1.12, w: sw - 0.6, h: 0.4, fontSize: 16, bold: true, color: NAVY });
    txt(s, sub, { x: x + 0.3, y: y + 1.55, w: sw - 0.6, h: 0.7, fontSize: 14, color: SLATE });
  });
  s.addNotes(
    "Key idea: a cGAN is trained to make its output indistinguishable from the observations. So the observations define 'realistic'. " +
    "The 24 h IMERG model takes 13 IFS fields, each as ensemble mean and ensemble standard deviation = 26 channels, plus elevation and land-sea mask. " +
    "The domain is 384 x 352 cells at 0.1 degrees; 198 of those cell centres fall inside Rwanda. " +
    "Operationally the 24 h model generates 1,000 members per forecast (forecast.yaml). A NaN in one channel propagates to all of them.");

  // ------------------------------------------------------------ 4 data families
  s = content(OPEN, "Three families of data feed the model");
  const fams = [
    ["MdCloudDownload", "Forecast inputs", "ECMWF IFS ensemble", [
      "50 members, summarised as ensemble mean and spread",
      "13 fields: tp, cp, t2m, sp, ssr, mcc, tcw, tcwv, tclw, tciw, tcrw, u700, v700 (plus CAPE in the 6 h model)",
      "6-hourly steps from the 00 UTC run"]],
    ["MdTerrain", "Static fields", "The same for every forecast", [
      "Elevation (metres, scaled ÷ 10,000)",
      "Land–sea mask (0 = water, 1 = land)",
      "Tell the model where mountains and lakes are"]],
    ["MdSatelliteAlt", "Observed truth", "Used to train and to score", [
      "IMERG satellite rainfall: 6 h and 24 h",
      "CHIRPS and RFE: 24 h totals",
      "Each gives a slightly different cGAN"]],
  ];
  const fw = (CW - 0.6) / 3;
  fams.forEach(([ic, h, sub, items], i) => {
    const x = X0 + i * (fw + 0.3);
    card(s, x, 1.55, fw, 4.4, { objectName: `family ${h}` });
    badge(s, ic, W, x + 0.3, 1.85, 0.7, [BLUE, GREEN, NAVY][i], h);
    txt(s, h, { x: x + 1.2, y: 1.85, w: fw - 1.4, h: 0.4, fontSize: 20, bold: true, color: NAVY });
    txt(s, sub, { x: x + 1.2, y: 2.25, w: fw - 1.4, h: 0.35, fontSize: 14, color: SLATE });
    s.addText(bullets(items, { paraSpaceAfter: 10 }), { isTextBox: true, x: x + 0.3, y: 2.9, w: fw - 0.55, h: 2.9, fontSize: 16, color: INK, valign: "top", margin: 0 });
  });
  card(s, X0, 6.13, CW, 0.58, { fill: { color: GOLD, transparency: 75 }, objectName: "note stations" });
  txt(s, "This week, Meteo Rwanda station records are the independent check on all three.",
    { x: X0 + 0.3, y: 6.13, w: CW - 0.6, h: 0.58, fontSize: 16, bold: true, color: NAVY, valign: "middle" });
  s.addNotes(
    "IFS: the operational input file IFS_<date>_00Z.nc holds <field>_ensemble_mean and <field>_ensemble_standard_deviation for each field. " +
    "tp total precipitation, cp convective precipitation, t2m 2 m temperature, sp surface pressure, ssr surface net solar radiation, mcc medium cloud cover, " +
    "tcw total column water, tcwv total column water vapour, tclw/tciw/tcrw column liquid water, ice and rain water, u700/v700 winds at 700 hPa. " +
    "The 6 h model adds CAPE (field set 6h_default). Truth: IMERG (mm/h), CHIRPS and RFE (mm/day, converted). " +
    "The gauges are not used in training, which makes them a genuinely independent check for validation.");

  // ------------------------------------------------------------ 5 pipeline
  s = content(OPEN, "From raw file to forecast: where today fits");
  const steps = ["Download and verify", "Quality control", "Aggregate to the window", "Units and physical limits",
    "Normalize", "Stack with static fields", "cGAN generates members", "Denormalize to mm/h"];
  const chipW = 1.35, gap = (CW - 8 * chipW) / 7;
  txt(s, "Today's session", { x: X0 + chipW + gap, y: 1.32, w: 4 * chipW + 3 * gap, h: 0.35, fontSize: 14, bold: true, color: BLUE, align: "center" });
  steps.forEach((t, i) => {
    const x = X0 + i * (chipW + gap), today = i >= 1 && i <= 4;
    s.addText(t, { shape: S.ROUNDED_RECTANGLE, rectRadius: 0.1, x, y: 1.95, w: chipW, h: 1.1,
      fill: { color: today ? NAVY : MIST }, line: { type: "none" }, fontSize: 14, bold: true,
      color: today ? WHITE : NAVY, align: "center", valign: "middle", margin: 4, objectName: `step chip ${i + 1}` });
    numDot(s, i + 1, x + chipW / 2 - 0.2, 1.72, 0.4, today ? GOLD : SLATE, today ? NAVY : WHITE, 12);
    if (i < 7) arrow(s, x + chipW + 0.02, 2.5, x + chipW + gap - 0.02);
  });
  s.addImage({ path: A("cgan-forecast-model-pipeline.png"), x: X0, y: 3.4, w: 7.9, h: 7.9 / (1071 / 420),
    altText: "SEWAA cGAN pipeline: IFS forecast variables, static fields and noise go to the generator; the discriminator compares generated rain maps with observations" });
  txt(s, "Figure: cGAN forecast model pipeline, SEWAA-forecasts repository", { x: X0, y: 6.5, w: 7.9, h: 0.3, fontSize: 11, color: SLATE });
  txt(s, "Inside step 7", { x: 9.0, y: 3.45, w: 3.73, h: 0.4, fontSize: 18, bold: true, color: NAVY });
  s.addText(bullets([
    "The generator turns IFS fields, static maps and random noise into rain maps",
    "The discriminator compares them with observed rain",
    "So the observations define what “realistic” means — their quality sets the ceiling",
  ]), { isTextBox: true, x: 9.0, y: 3.95, w: 3.73, h: 2.8, fontSize: 15, color: INK, valign: "top", margin: 0 });
  s.addNotes(
    "Walk the chain left to right. Step 1 is in run_forecast.py; steps 3 to 6 are in data.py (load_fcst / load_fcst_operational) " +
    "and forecast_date.py; step 8 is denormalise(): rain = 10^y - 1, capped at 100 mm/h. " +
    "Today covers steps 2 to 5 plus what happens when data is missing at any step.");

  // ------------------------------------------------------------ section 1
  s = divider("Quality control", "01", "Quality control", "Catch bad data before the model learns from it");
  s.addNotes("About 30 minutes: what goes wrong, five layers of checks, and a flagging recipe for Rwanda gauges.");

  // ------------------------------------------------------------ 6 what goes wrong
  s = content("Quality control", "What goes wrong in meteorological data");
  const wrong = [
    ["MdCloudDownload", "IFS forecast files", [
      "Truncated or corrupt downloads", "Missing lead times in the file", "NaN or Inf inside a field",
      "Small negative rain after regridding"],
      "Real case: on 28 January 2024 the u700 and v700 fields arrived entirely NaN."],
    ["MdSatelliteAlt", "Satellite rainfall", [
      "NaN over sea and at domain edges", "Units differ: mm/h (IMERG), mm/day (CHIRPS, RFE)",
      "Retrieval errors over complex terrain", "IMERG Early, Late and Final runs differ"],
      "Satellite rain is itself an estimate — check it against gauges, especially on high ground."],
    ["MdSensors", "Rain gauges", [
      "Missing values coded as −99 or 9999", "A stuck sensor repeating one value", "Typing and unit errors",
      "Different daily reading times"],
      "A gauge read at 08:00 local covers 06–06 UTC; mixing reading times shifts rain into the wrong day."],
  ];
  wrong.forEach(([ic, h, items, call], i) => {
    const x = X0 + i * (fw + 0.3);
    card(s, x, 1.55, fw, 5.1, { objectName: `source ${h}` });
    badge(s, ic, W, x + 0.3, 1.8, 0.65, [NAVY, BLUE, GREEN][i], h);
    txt(s, h, { x: x + 1.1, y: 1.8, w: fw - 1.3, h: 0.65, fontSize: 19, bold: true, color: NAVY, valign: "middle" });
    s.addText(bullets(items), { isTextBox: true, x: x + 0.3, y: 2.7, w: fw - 0.55, h: 2.4, fontSize: 15, color: INK, valign: "top", margin: 0 });
    card(s, x + 0.2, 5.15, fw - 0.4, 1.3, { fill: { color: WHITE }, shadow: shadow(), objectName: `callout ${h}` });
    txt(s, call, { x: x + 0.4, y: 5.25, w: fw - 0.8, h: 1.1, fontSize: 14, italic: true, color: NAVY, valign: "middle" });
  });
  s.addNotes(
    "The 28 January 2024 case is documented in forecast_date_MW.py: all-NaN u700/v700 in the IFS input. " +
    "Without a guard, a NaN channel poisons the day's CRPS and the running mean. " +
    "Regridding can leave tiny negative precipitation; the code clips all non-negative fields at zero. " +
    "For gauges, ask participants which of these they see most often in Meteo Rwanda's network.");

  // ------------------------------------------------------------ 7 five checks
  s = content("Quality control", "Layer the checks: five tests, from file to field");
  const hdr = (t) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY } } });
  const stat = (t, fill, transp) => ({ text: t, options: { bold: true, color: NAVY, fill: { color: fill, transparency: transp } } });
  const rows = [
    [hdr("Check"), hdr("The question"), hdr("Example rule"), hdr("In SEWAA code today")],
    [{ text: "1  Integrity", options: { bold: true, color: NAVY } }, "Does the file open, with every time step?",
      "Open with xarray; count valid_time records; keep partial downloads out", stat("Yes: run_forecast.py", GREEN, 75)],
    [{ text: "2  Range", options: { bold: true, color: NAVY } }, "Is each value physically possible?",
      "Rain ≥ 0; cloud cover 0–1; flag t2m outside the training range 270.9–322.0 K", stat("Partly: negatives clipped to 0", GOLD, 60)],
    [{ text: "3  Consistency", options: { bold: true, color: NAVY } }, "Do related fields agree?",
      "cp ≤ tp; tcwv ≤ tcw; ensemble spread ≥ 0", stat("Recommended", SLATE, 85)],
    [{ text: "4  Time", options: { bold: true, color: NAVY } }, "Is the change over time believable?",
      "Spikes, sudden steps, one value repeated for days", stat("Recommended for gauges", SLATE, 85)],
    [{ text: "5  Space", options: { bold: true, color: NAVY } }, "Does it agree with its neighbours?",
      "Buddy check against nearby gauges and the IMERG cell", stat("Recommended for gauges", SLATE, 85)],
  ];
  s.addTable(rows, { x: X0, y: 1.55, w: CW, colW: [1.95, 3.0, 4.55, 2.633], rowH: [0.5, 0.82, 0.82, 0.82, 0.82, 0.82],
    fontSize: 14, color: INK, valign: "middle", border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.05, 0.1, 0.05, 0.1] });
  txt(s, "The pipeline already covers check 1 and part of check 2. Checks 3 to 5 are what this workshop can add for Rwanda.",
    { x: X0, y: 6.3, w: CW, h: 0.4, fontSize: 14, italic: true, color: SLATE });
  s.addNotes(
    "Check 1 is implemented in run_forecast.py: files download to a temporary .part file and are only renamed into place once they open as valid NetCDF; " +
    "a forecast output is only accepted if it has the expected number of valid_time records. " +
    "Check 2: data.py and forecast_date.py apply max(x, 0) to non-negative fields. The 270.9-322.0 K range is the 2018 t2m range in FCSTNorm2018.pkl: " +
    "values outside it are not necessarily wrong, but they are outside what the model was trained on. " +
    "Check 3: convective rain is part of total rain, and water vapour is part of total column water, so cp <= tp and tcwv <= tcw must hold.");

  // ------------------------------------------------------------ 8 flags
  s = content("Quality control", "Flag, don't delete: a QC recipe for Rwanda gauges");
  card(s, X0, 1.55, 4.1, 5.1, { objectName: "flag scale" });
  txt(s, "Flag scale", { x: X0 + 0.3, y: 1.75, w: 3.5, h: 0.4, fontSize: 18, bold: true, color: NAVY });
  [["0", "Good", "passed every check", GREEN], ["1", "Suspect", "review before use", GOLD],
   ["2", "Erroneous", "keep out of the scores", RED], ["9", "Missing", "no value recorded", SLATE]].forEach(([n, l, d, col], i) => {
    const y = 2.4 + i * 1.0;
    s.addText(n, { shape: S.ROUNDED_RECTANGLE, rectRadius: 0.08, x: X0 + 0.3, y, w: 0.65, h: 0.65, fill: { color: col },
      line: { type: "none" }, fontSize: 22, bold: true, color: i === 1 ? NAVY : WHITE, align: "center", valign: "middle", margin: 0 });
    txt(s, [{ text: l, options: { bold: true, fontSize: 17, color: NAVY, breakLine: true } }, { text: d, options: { fontSize: 14, color: SLATE } }],
      { x: X0 + 1.15, y: y - 0.02, w: 2.8, h: 0.7 });
  });
  const rules = [
    ["MdHelpOutline", "Missing codes", "Convert −99, −999 and 9999 to empty values; flag 9"],
    ["MdWarningAmber", "Gross error", "Negative totals, or totals above the station's highest recorded day: flag 1 and review"],
    ["MdHistory", "Persistence", "The same non-zero total three or more days running: flag 1"],
    ["MdPlace", "Buddy check", "0 mm while three or more gauges within about 25 km and the IMERG cell report more than 10 mm: flag 1"],
    ["MdSchedule", "Reading time", "Make every daily total cover 06–06 UTC (08:00–08:00 local) before comparing with the cGAN"],
  ];
  rules.forEach(([ic, h, t], i) => {
    const y = 1.55 + i * 0.97;
    badge(s, ic, W, 5.05, y + 0.08, 0.55, BLUE, h);
    txt(s, [{ text: h, options: { bold: true, fontSize: 16, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 14 } }],
      { x: 5.85, y, w: XR - 5.85, h: 0.9 });
  });
  txt(s, "Starting thresholds: tune them with Meteo Rwanda's station climatology. Keep the raw value next to its flag.",
    { x: 5.05, y: 6.35, w: XR - 5.05, h: 0.35, fontSize: 12, italic: true, color: SLATE });
  s.addNotes(
    "Principle: never overwrite or delete an observation. Store raw value, flag, and a short reason, so QC can be reviewed and repeated. " +
    "The thresholds here are starting points, not standards: 25 km and 10 mm suit a dense network; adjust for Rwanda's gauge density and terrain. " +
    "Rwanda is UTC+2, so the 06 UTC reading is 08:00 local time. The 24 h cGAN windows start 6 hours after the 00 UTC run, i.e. 06-06 UTC.");

  // ------------------------------------------------------------ section 2
  s = divider("Preprocessing", "02", "Preprocessing", "Same grid, same units, same time window — before any comparison");
  s.addNotes("About 25 minutes: aggregation, units, grid and clock, and how the training sample is balanced.");

  // ------------------------------------------------------------ 9 aggregation
  s = content("Preprocessing", "Step 1: turn 6-hourly IFS steps into one 24 h input");
  const hx = (h) => 2.45 + h * 0.235; // hours -> x
  txt(s, [{ text: "Accumulated", options: { bold: true, fontSize: 16, color: NAVY, breakLine: true } }, { text: "tp, cp, ssr", options: { fontSize: 14, color: SLATE } }],
    { x: X0, y: 1.6, w: 1.75, h: 0.7 });
  for (let k = 0; k < 4; k++) {
    s.addText("1/4", { shape: S.ROUNDED_RECTANGLE, rectRadius: 0.06, x: hx(6 * k) + 0.03, y: 1.6, w: 6 * 0.235 - 0.06, h: 0.65,
      fill: { color: BLUE }, line: { type: "none" }, fontSize: 18, bold: true, color: WHITE, align: "center", valign: "middle", margin: 0 });
  }
  txt(s, [{ text: "Instantaneous", options: { bold: true, fontSize: 16, color: NAVY, breakLine: true } }, { text: "all other fields", options: { fontSize: 14, color: SLATE } }],
    { x: X0, y: 2.85, w: 1.75, h: 0.7 });
  s.addShape(S.LINE, { x: hx(0), y: 3.45, w: hx(24) - hx(0), h: 0, line: { color: NAVY, width: 2 } });
  ["1/8", "1/4", "1/4", "1/4", "1/8"].forEach((wt, k) => {
    const cx = hx(6 * k);
    s.addShape(S.OVAL, { x: cx - 0.16, y: 3.29, w: 0.32, h: 0.32, fill: { color: GREEN }, line: { color: WHITE, width: 1.5 } });
    txt(s, wt, { x: cx - 0.4, y: 2.8, w: 0.8, h: 0.4, fontSize: 18, bold: true, color: GREEN, align: "center" });
    txt(s, `+${6 * k} h`, { x: cx - 0.4, y: 3.7, w: 0.8, h: 0.3, fontSize: 12, color: SLATE, align: "center" });
  });
  const sub = (t) => ({ text: t, options: { subscript: true } });
  const plain = (t) => ({ text: t });
  card(s, 8.85, 1.55, XR - 8.85, 1.15, { objectName: "formula accumulated" });
  txt(s, [{ text: "Accumulated: mean of four steps", options: { bold: true, color: NAVY, breakLine: true } },
    plain("value = (x"), sub("1"), plain(" + x"), sub("2"), plain(" + x"), sub("3"), plain(" + x"), sub("4"), plain(") / 4")],
    { x: 9.1, y: 1.68, w: XR - 9.3, h: 0.9, fontSize: 16 });
  card(s, 8.85, 2.85, XR - 8.85, 1.15, { objectName: "formula instantaneous" });
  txt(s, [{ text: "Instantaneous: trapezium rule", options: { bold: true, color: NAVY, breakLine: true } },
    plain("value = (½x"), sub("0"), plain(" + x"), sub("6"), plain(" + x"), sub("12"), plain(" + x"), sub("18"), plain(" + ½x"), sub("24"), plain(") / 4")],
    { x: 9.1, y: 2.98, w: XR - 9.3, h: 0.9, fontSize: 16 });
  card(s, X0, 4.35, CW, 1.35, { fill: { color: WHITE }, line: { color: "D5DEE6", width: 1 }, shadow: shadow(), objectName: "spread rule" });
  badge(s, "MdFunctions", HEX.dk2, X0 + 0.3, 4.7, 0.65, GOLD, "spread");
  txt(s, [{ text: "Ensemble spread: average the variances, then take the square root", options: { bold: true, fontSize: 18, color: NAVY, breakLine: true } },
    { text: "spread = √(mean of sd²). Averaging the standard deviations directly would understate the spread.", options: { fontSize: 15 } }],
    { x: X0 + 1.2, y: 4.55, w: CW - 1.5, h: 1.0, valign: "middle" });
  badge(s, "MdCode", W, X0, 6.0, 0.45, SLATE, "code reference");
  txt(s, "In the code: data.py → load_fcst() for training, forecast_date.py for operational runs",
    { x: X0 + 0.65, y: 6.0, w: CW - 0.7, h: 0.45, fontSize: 14, color: SLATE, valign: "middle" });
  s.addNotes(
    "IFS gives values every 6 hours. Rain and radiation are accumulations over each 6 h step, so the 24 h value is the mean of the four steps. " +
    "Temperature, pressure, winds, cloud and water columns are snapshots, so the code integrates them with the trapezium rule over the five time points " +
    "(half weight on the two ends). Spread: by Jensen's inequality, the mean of standard deviations is never larger than the root-mean of the variances, " +
    "so averaging SDs would systematically shrink the uncertainty the cGAN sees.");

  // ------------------------------------------------------------ 10 units
  s = content("Preprocessing", "Step 2: convert units and enforce physics");
  const uh = (t) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY } } });
  const urow = (a, b, c, d) => [{ text: a, options: { bold: true, color: NAVY } }, b, c, d];
  s.addTable([
    [uh("Variable"), uh("Arrives as"), uh("Model uses"), uh("Conversion")],
    urow("tp, cp (rain)", "metres per 6 h step", "mm/h", "× 1,000 ÷ 6"),
    urow("ssr (solar)", "J m⁻² per 6 h step", "W m⁻²", "÷ (6 × 3,600)"),
    urow("Non-negative fields", "tiny negatives after regridding", "≥ 0", "clip: max(x, 0)"),
    urow("CHIRPS, RFE truth", "mm/day, NaN over water", "mm/h, 0 over water", "÷ 24; NaN → 0"),
    urow("IMERG truth", "mm/h", "mm/h", "none"),
    urow("Elevation", "metres", "about 0 to 0.5", "÷ 10,000"),
  ], { x: X0, y: 1.55, w: CW, colW: [2.75, 3.4, 2.6, 3.383], rowH: 0.6, fontSize: 15, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.05, 0.12, 0.05, 0.12] });
  card(s, X0, 5.95, CW, 0.75, { fill: { color: GOLD, transparency: 70 }, objectName: "units warning" });
  badge(s, "MdWarningAmber", HEX.dk2, X0 + 0.2, 6.05, 0.55, WHITE, "units warning");
  txt(s, "A factor-of-24 slip is easy to make: a 24 mm day read as 24 mm/h becomes a 576 mm day.",
    { x: X0 + 0.95, y: 5.95, w: CW - 1.1, h: 0.75, fontSize: 16, bold: true, color: NAVY, valign: "middle" });
  s.addNotes(
    "These conversions are in forecast_date.py (operational, 6-hourly steps): rain is multiplied by 1000 (m to mm) and divided by 6 (per 6 h step to per hour); " +
    "ssr is divided by 6 x 3600 seconds to turn J/m2 into W/m2. CHIRPS and RFE are daily totals, so dataset_config.py sets truth_unit_conversion = 1/24 and " +
    "truth_nan_to_zero = True. Elevation is divided by 10,000 in load_hires_constants(). Ask: which units do Meteo Rwanda's archives use for daily rain?");

  // ------------------------------------------------------------ 11 grid & clock
  s = content("Preprocessing", "Step 3: one grid and one clock for every source");
  s.addImage({ path: A("rwanda_elev_grid.png"), x: X0, y: 1.42, w: 5.0 * 1.3874, h: 5.0,
    altText: "Elevation of Rwanda on the 0.1 degree cGAN grid with province boundaries, Kigali and Huye marked" });
  txt(s, "Elevation as the cGAN sees it (datasets/shared/elev.nc), with province boundaries", { x: X0, y: 6.47, w: 6.94, h: 0.3, fontSize: 11, color: SLATE });
  const gstats = [
    ["0.1°", "grid spacing, about 11 km: 384 × 352 cells over the ICPAC domain"],
    ["198", "grid cells cover Rwanda"],
    ["3,229 m", "highest Rwandan cell on the grid; Karisimbi's summit is 4,507 m"],
    ["06–06 UTC", "the 24 h window the cGAN forecasts: lead times start at +6 h"],
  ];
  gstats.forEach(([n, t], i) => {
    const y = 1.5 + i * 1.27;
    txt(s, n, { x: 7.9, y, w: 4.83, h: 0.52, fontSize: 28, bold: true, color: BLUE });
    txt(s, t, { x: 7.9, y: y + 0.52, w: 4.83, h: 0.62, fontSize: 15 });
  });
  s.addNotes(
    "The domain runs from 13.65 S to 24.65 N and 19.15 E to 54.25 E. On this grid the highest Rwandan cell is 3,229 m, more than 1,200 m below Karisimbi's summit: " +
    "the grid smooths the terrain. A gauge measures a point; a cGAN value is an 11 km box average. Expect a gauge on a ridge or in a valley to differ " +
    "from its cell even when the forecast is good. That is representativeness error, not necessarily model error. " +
    "Clock: forecast_date.py uses lead times 6, 30, 54, 78, 102, 126 and 150 h for its seven 24 h windows, i.e. 06-06 UTC days. " +
    "Gauge totals must cover the same window. Huye is marked because of Friday's field visit to the upper-air station.");

  // ------------------------------------------------------------ 12 balancing
  s = content("Preprocessing", "Step 4: balance the training sample");
  s.addChart(pres.charts.BAR, [{ name: "Share of training patches", labels: ["< 0.2", "0.2–0.3", "0.3–0.45", "≥ 0.45"], values: [40, 30, 20, 10] }], {
    x: X0, y: 1.5, w: 6.5, h: 5.0, barDir: "col", chartColors: [HEX.accent1, HEX.accent1, HEX.accent1, HEX.accent1],
    showTitle: true, title: "Share of training patches drawn from each rain class", titleFontSize: 14, titleColor: HEX.dk2, titleFontFace: "+mn-lt",
    showValue: true, dataLabelPosition: "outEnd", dataLabelFormatCode: '0"%"', dataLabelFontSize: 14, dataLabelColor: HEX.dk2, dataLabelFontFace: "+mn-lt",
    catAxisLabelColor: HEX.accent5, valAxisLabelColor: HEX.accent5, catAxisLabelFontSize: 13, valAxisLabelFontSize: 12,
    catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt", valAxisMaxVal: 50, valAxisMinVal: 0, valAxisMajorUnit: 10, valAxisLabelFormatCode: '0"%"',
    showCatAxisTitle: true, catAxisTitle: "Mean rain rate over a 128 × 128 patch (mm/h)", catAxisTitleFontSize: 13, catAxisTitleColor: HEX.accent5, catAxisTitleFontFace: "+mn-lt",
    valGridLine: { color: "E3E9EE", size: 0.75 }, catGridLine: { style: "none" }, showLegend: false, barGapWidthPct: 60,
  });
  [["Cut 128 × 128-cell patches at random from each training day (2018–2021)"],
   ["Throw away any patch with even one invalid truth pixel: gaps are never filled"],
   ["Sort the patches into four classes by mean rain rate"],
   ["Draw 40 / 30 / 20 / 10 % from the classes, so wet patches are seen more often than in nature"]].forEach(([t], i) => {
    const y = 1.6 + i * 0.95;
    numDot(s, i + 1, 7.5, y, 0.5, NAVY, WHITE, 14);
    txt(s, t, { x: 8.2, y: y - 0.02, w: XR - 8.2, h: 0.85, fontSize: 15 });
  });
  card(s, 7.5, 5.55, XR - 7.5, 1.0, { fill: { color: GOLD, transparency: 70 }, objectName: "validation note" });
  txt(s, "For validation in Rwanda, score every day — never the rebalanced sample.",
    { x: 7.75, y: 5.55, w: XR - 8.0, h: 1.0, fontSize: 16, bold: true, color: NAVY, valign: "middle" });
  s.addNotes(
    "From tfrecords_generator.py and config.yaml (24 h model). Most patches in nature are dry, so without rebalancing the model would mostly learn 'no rain'. " +
    "The bins are on the patch-mean rain rate: below 0.2, 0.2-0.3, 0.3-0.45 and at least 0.45 mm/h; training_weights = [0.4, 0.3, 0.2, 0.1]. " +
    "Because training over-represents wet patches, verification must use the full, natural sequence of days, otherwise scores look better than reality.");

  // ------------------------------------------------------------ section 3
  s = divider("Normalization", "03", "Normalization", "Put every field on a comparable scale, with constants from the training data");
  s.addNotes("About 25 minutes: why, the four rules, a worked example, the rainfall transform, and how to keep the constants safe.");

  // ------------------------------------------------------------ 13 magnitudes
  s = content("Normalization", "Raw inputs span five orders of magnitude");
  const fields = ["sp", "ssr", "t2m", "tcw", "tcwv", "v700", "u700", "tp", "tcrw", "cp", "tclw", "tciw", "mcc"];
  const raw = [103549, 924.6, 322.0, 123.2, 76.85, 36.46, 34.59, 23.43, 14.97, 11.58, 3.473, 2.589, 1.0];
  const nrm = [1.57, 1.0, 4.18, 1.0, 1.0, 1.0, 1.0, 1.39, 1.0, 1.10, 1.0, 1.0, 1.0];
  s.addChart(pres.charts.BAR, [
    { name: "Largest raw value in 2018 training data", labels: fields, values: raw },
    { name: "Largest absolute value after normalization", labels: fields, values: nrm },
  ], {
    x: X0, y: 1.45, w: 8.7, h: 4.95, barDir: "col", barGrouping: "clustered", chartColors: [HEX.accent5, HEX.accent2],
    valAxisLogScaleBase: 10, valAxisMinVal: 0.1, valAxisMaxVal: 1000000, valAxisLabelFormatCode: "#,##0.#",
    catAxisLabelColor: HEX.accent5, valAxisLabelColor: HEX.accent5, catAxisLabelFontSize: 13, valAxisLabelFontSize: 12,
    catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt",
    valGridLine: { color: "E3E9EE", size: 0.75 }, catGridLine: { style: "none" },
    showLegend: true, legendPos: "t", legendFontSize: 13, legendColor: HEX.dk1, legendFontFace: "+mn-lt", barGapWidthPct: 40,
  });
  txt(s, "Logarithmic scale. Source: FCSTNorm2018.pkl, IMERG 24 h model, SEWAA-forecasts repository",
    { x: X0, y: 6.45, w: 8.7, h: 0.3, fontSize: 11, color: SLATE });
  card(s, 9.65, 1.55, XR - 9.65, 4.85, { objectName: "magnitude callout" });
  txt(s, [{ text: "10", options: {} }, { text: "5", options: { superscript: true } }], { x: 9.95, y: 1.8, w: 2.6, h: 1.1, fontSize: 60, bold: true, color: BLUE });
  txt(s, "gap between the largest raw input (surface pressure, about 103,500 Pa) and the smallest (cloud cover, 0–1)",
    { x: 9.95, y: 2.95, w: XR - 10.25, h: 1.5, fontSize: 15 });
  txt(s, "After normalization every field peaks between about 1 and 4, so no single field dominates training.",
    { x: 9.95, y: 4.55, w: XR - 10.25, h: 1.6, fontSize: 15, bold: true, color: NAVY });
  s.addNotes(
    "Neural networks learn by gradient descent. If one input is 100,000 and another is 0.01, the large one dominates the gradients and the small one is " +
    "effectively ignored, even if it carries the signal (e.g. column rain water tcrw). Normalization puts all fields on a similar footing. " +
    "The grey bars are the 2018 maxima; gold bars are the largest absolute values after each field's rule. t2m reaches about 4.2 because it is a z-score.");

  // ------------------------------------------------------------ 14 four rules
  s = content("Normalization", "Four rules, matched to the physics of each field");
  const rulesN = [
    ["MdWaterDrop", "Rainfall", [plain("log"), sub("10"), plain("(1 + x)")], "tp, cp, and the observed truth", "Tames the heavy tail; zero rain stays zero", BLUE],
    ["MdThermostat", "Far from zero", [plain("(x − mean) / std")], "sp, t2m", "Mean removed from the ensemble mean, not from the spread", RED],
    ["MdLayers", "Never negative", [plain("x / max")], "tcw, tcwv, tclw, tciw, tcrw, ssr (and cape)", "Maps 0 … max onto 0 … 1", GREEN],
    ["MdAir", "Signed winds", [plain("x / max(|min|, max)")], "u700, v700", "Keeps the direction: −1 … +1", NAVY],
  ];
  const rw = (CW - 0.3) / 2, rh = 2.15;
  rulesN.forEach(([ic, name, formula, flds, why, col], i) => {
    const x = X0 + (i % 2) * (rw + 0.3), y = 1.5 + Math.floor(i / 2) * (rh + 0.3);
    card(s, x, y, rw, rh, { objectName: `rule ${name}` });
    badge(s, ic, W, x + 0.3, y + 0.3, 0.65, col, name);
    txt(s, name, { x: x + 1.2, y: y + 0.22, w: rw - 1.4, h: 0.45, fontSize: 19, bold: true, color: NAVY });
    txt(s, formula, { x: x + 1.2, y: y + 0.7, w: rw - 1.4, h: 0.5, fontSize: 22, bold: true, color: col });
    txt(s, flds, { x: x + 1.2, y: y + 1.22, w: rw - 1.4, h: 0.35, fontSize: 15 });
    txt(s, why, { x: x + 1.2, y: y + 1.6, w: rw - 1.4, h: 0.4, fontSize: 14, color: SLATE });
  });
  txt(s, "Left as they are: mcc (already 0–1) and the land–sea mask. Elevation is divided by 10,000 m.",
    { x: X0, y: 6.3, w: CW, h: 0.4, fontSize: 15, italic: true, color: SLATE });
  s.addNotes(
    "These are the exact branches in load_fcst() / forecast_date.py. Rain uses log10(1+x) because it is zero-inflated and heavy-tailed. " +
    "Surface pressure and temperature are large positive numbers with small variations, so a z-score is used; note the code subtracts the mean only " +
    "from the ensemble-mean channel, because the spread is already a deviation. Non-negative fields are divided by their 2018 maximum. " +
    "Winds keep their sign and are divided by the larger of |min| and max, so they stay within -1 to +1.");

  // ------------------------------------------------------------ 15 worked example
  s = content("Normalization", "Worked example: one grid cell near Kigali");
  const eh = (t) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY } } });
  const erow = (f, r, rule, v) => [{ text: f, options: { bold: true, color: NAVY } }, r, rule, { text: v, options: { bold: true, color: BLUE, align: "right" } }];
  s.addTable([
    [eh("Field"), eh("Raw value"), eh("Rule"), { text: "Normalized", options: { bold: true, color: WHITE, fill: { color: NAVY }, align: "right" } }],
    erow("t2m", "293 K (about 20 °C)", "(293 − 298.36) / 5.64", "−0.95"),
    erow("sp", "85,000 Pa", "(85,000 − 94,920) / 5,503", "−1.80"),
    erow("tcwv", "35 kg m⁻²", "35 / 76.85", "0.46"),
    erow("u700", "−8 m s⁻¹ (easterly)", "−8 / 34.59", "−0.23"),
    erow("tp", "1.5 mm/h", "log₁₀(1 + 1.5)", "0.40"),
    erow("elevation", "1,550 m", "1,550 / 10,000", "0.155"),
  ], { x: X0, y: 1.55, w: 7.9, colW: [1.35, 2.35, 2.85, 1.35], rowH: 0.62, fontSize: 15, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.05, 0.12, 0.05, 0.12] });
  txt(s, "Constants from FCSTNorm2018.pkl. Raw values chosen to resemble a Kigali-area cell; this is not a real forecast.",
    { x: X0, y: 6.05, w: 7.9, h: 0.6, fontSize: 12, italic: true, color: SLATE });
  card(s, 8.85, 1.55, XR - 8.85, 5.1, { objectName: "number line" });
  txt(s, "Where they land", { x: 9.1, y: 1.7, w: 3.4, h: 0.4, fontSize: 17, bold: true, color: NAVY });
  const lx = 10.55, vy = (v) => 2.45 + (1 - v) * 1.15; // +1 at top, -2 at bottom
  s.addShape(S.LINE, { x: lx, y: vy(1), w: 0, h: vy(-2) - vy(1), line: { color: NAVY, width: 2 } });
  [1, 0, -1, -2].forEach((t) => {
    s.addShape(S.LINE, { x: lx - 0.1, y: vy(t), w: 0.2, h: 0, line: { color: NAVY, width: 1.5 } });
    txt(s, (t > 0 ? "+" : t < 0 ? "−" : "") + Math.abs(t), { x: lx - 0.75, y: vy(t) - 0.15, w: 0.5, h: 0.3, fontSize: 12, color: SLATE, align: "right" });
  });
  const pts = [["tcwv 0.46", 0.46, "r"], ["tp 0.40", 0.40, "l"], ["elevation 0.155", 0.155, "r"], ["u700 −0.23", -0.23, "r"], ["t2m −0.95", -0.95, "r"], ["sp −1.80", -1.80, "r"]];
  pts.forEach(([label, v, side]) => {
    s.addShape(S.OVAL, { x: lx - 0.09, y: vy(v) - 0.09, w: 0.18, h: 0.18, fill: { color: BLUE }, line: { color: WHITE, width: 1 } });
    if (side === "r") txt(s, label, { x: lx + 0.2, y: vy(v) - 0.15, w: 1.85, h: 0.3, fontSize: 13, color: INK, valign: "middle" });
    else txt(s, label, { x: lx - 1.65, y: vy(v) - 0.15, w: 1.4, h: 0.3, fontSize: 13, color: INK, align: "right", valign: "middle" });
  });
  txt(s, "All six fall between −2 and +1", { x: 9.1, y: 6.05, w: XR - 9.3, h: 0.4, fontSize: 15, bold: true, color: GREEN });
  s.addNotes(
    "Walk through each line. 85,000 Pa is roughly the surface pressure at Kigali's altitude (~1,550 m). Its z-score is -1.8 because the 2018 mean " +
    "is dominated by lower terrain across the domain. That is fine: the model was trained with the same constants. " +
    "The u700 divisor is 34.59 because |min| (34.59) is larger than max (32.61). The point of the slide: after normalization, inputs that differ by " +
    "five orders of magnitude become numbers of the same size.");

  // ------------------------------------------------------------ 16 log transform
  s = content("Normalization", "Why rainfall gets log₁₀(1 + x)");
  const xs = [], ys = [];
  for (let x = 0; x <= 100; x += 1) { xs.push(x); ys.push(Math.log10(1 + x)); }
  s.addChart(pres.charts.SCATTER, [{ name: "X", values: xs }, { name: "log10(1 + x)", values: ys }], {
    x: X0, y: 1.45, w: 7.5, h: 5.0, chartColors: [HEX.accent1], lineSize: 3, lineDataSymbol: "none", showLegend: false,
    valAxisMinVal: 0, valAxisMaxVal: 2.2, valAxisMajorUnit: 0.5, catAxisMinVal: 0, catAxisMaxVal: 100, catAxisMajorUnit: 20,
    showValAxisTitle: true, valAxisTitle: "Normalized value", valAxisTitleFontSize: 13, valAxisTitleColor: HEX.accent5, valAxisTitleFontFace: "+mn-lt",
    showCatAxisTitle: true, catAxisTitle: "Rain rate (mm/h)", catAxisTitleFontSize: 13, catAxisTitleColor: HEX.accent5, catAxisTitleFontFace: "+mn-lt",
    catAxisLabelColor: HEX.accent5, valAxisLabelColor: HEX.accent5, catAxisLabelFontSize: 12, valAxisLabelFontSize: 12,
    catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt",
    valGridLine: { color: "E3E9EE", size: 0.75 }, catGridLine: { style: "none" },
  });
  const lh = (t, al) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY }, align: al } });
  s.addTable([
    [lh("Rain rate (mm/h)", "left"), lh("log₁₀(1 + x)", "right")],
    ...[[0, "0.00"], [1, "0.30"], [5, "0.78"], [10, "1.04"], [50, "1.71"], [100, "2.00"]].map(([a, b]) => [String(a), { text: b, options: { align: "right", bold: true, color: BLUE } }]),
  ], { x: 8.5, y: 1.55, w: XR - 8.5, colW: [2.2, XR - 8.5 - 2.2], rowH: 0.45, fontSize: 15, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.04, 0.12, 0.04, 0.12] });
  card(s, 8.5, 4.95, XR - 8.5, 1.55, { fill: { color: BLUE, transparency: 88 }, objectName: "log note" });
  txt(s, [{ text: "The +1 keeps dry pixels at exactly 0.", options: { bold: true, color: NAVY, breakLine: true } },
    { text: "After the cGAN: rain = 10" }, { text: "y", options: { superscript: true } }, { text: " − 1, capped at 100 mm/h." }],
    { x: 8.75, y: 5.05, w: XR - 9.0, h: 1.35, fontSize: 15, valign: "middle" });
  s.addNotes(
    "Rain is mostly zero with a long tail of heavy events. The log compresses the tail: going from 50 to 100 mm/h adds only 0.29, " +
    "while 0 to 1 mm/h adds 0.30, so light and moderate rain stay visible to the model. log(0) is undefined, hence the +1. " +
    "denormalise() in data.py inverts the transform and caps output at 100 mm/h. The observed truth goes through the same transform during training.");

  // ------------------------------------------------------------ 17 golden rules
  s = content("Normalization", "Golden rules for normalization constants");
  const gold = [
    ["MdLock", "Compute on training data only", "Statistics come from IFS 2018; never recompute them on the period you are validating"],
    ["MdInventory2", "Ship them with the model", "FCSTNorm2018.pkl sits beside the weights; training and forecasting must read the same file"],
    ["MdStorage", "Treat the file as binary", "A Windows line-ending checkout corrupts it; the repository marks *.pkl as binary"],
    ["MdSpeed", "Sanity-check the stacked input", "Every channel should be of order 1; |x| > 10 or any NaN points to a units or constants problem"],
    ["MdAutoFixHigh", "New dataset, new constants", "CHIRPS has its own file: its stored tp maximum is 5.86, against 23.43 for IMERG"],
  ];
  gold.forEach(([ic, h, t], i) => {
    const y = 1.5 + i * 1.02;
    badge(s, ic, W, X0, y + 0.08, 0.58, i === 0 ? RED : NAVY, h);
    txt(s, [{ text: h, options: { bold: true, fontSize: 17, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 14 } }],
      { x: X0 + 0.85, y, w: 6.45, h: 0.95 });
  });
  txt(s, "Inside FCSTNorm2018.pkl (IMERG 24 h model)", { x: 8.2, y: 1.5, w: XR - 8.2, h: 0.4, fontSize: 16, bold: true, color: NAVY });
  const kh = (t) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY }, align: "right" } });
  const kr = (f, a, b, c, d) => [{ text: f, options: { bold: true, color: NAVY } }, ...[a, b, c, d].map((v) => ({ text: v, options: { align: "right" } }))];
  s.addTable([
    [{ text: "Field", options: { bold: true, color: WHITE, fill: { color: NAVY } } }, kh("min"), kh("max"), kh("mean"), kh("std")],
    kr("tp", "0", "23.43", "0.096", "0.199"),
    kr("t2m", "270.9", "322.0", "298.4", "5.64"),
    kr("sp", "65,720", "103,549", "94,920", "5,503"),
    kr("tcwv", "0.47", "76.85", "30.81", "13.03"),
    kr("u700", "−34.59", "32.61", "−1.31", "4.93"),
  ], { x: 8.2, y: 2.0, w: XR - 8.2, colW: [0.8, 0.95, 0.95, 0.95, XR - 8.2 - 3.65], rowH: 0.5, fontSize: 14, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.04, 0.08, 0.04, 0.08] });
  txt(s, "Units as the model uses them: tp in mm/h, t2m in K, sp in Pa, tcwv in kg m⁻², u700 in m s⁻¹.",
    { x: 8.2, y: 5.15, w: XR - 8.2, h: 0.6, fontSize: 12, italic: true, color: SLATE });
  s.addNotes(
    "Rule 1 avoids information leaking from the test period into the model. Rule 2: data.py loads FCSTNorm2018.pkl at import; forecast_date.py asserts it loaded. " +
    "Rule 3 is a real incident: .gitattributes in the repository explains that a CRLF checkout on Windows corrupts FCSTNorm*.pkl and the forecast fails to start. " +
    "Rule 4: sp can legitimately reach about -5.3 over the highest terrain, so use a generous threshold. " +
    "Rule 5: each dataset (IMERG, CHIRPS, RFE) has its own normalization file under datasets/<name>/24h.");

  // ------------------------------------------------------------ section 4
  s = divider("Missing data", "04", "Handling missing data", "Know why it is missing before you decide how to fill it");
  s.addNotes("About 25 minutes: why data goes missing, what the pipeline does today, how to fill gauge gaps, and what it means for scoring.");

  // ------------------------------------------------------------ 18 mechanisms
  s = content("Missing data", "Why data goes missing changes what we may do");
  const mech = [
    ["MdBatteryAlert", "Bad luck", "Missing completely at random (MCAR)", "A logger battery dies on an ordinary day.", "Safe to drop the day, or fill it from neighbours.", GREEN],
    ["MdEventBusy", "Predictable gaps", "Missing at random (MAR)", "A manual gauge is not read on a public holiday, so two days arrive as one total.", "Fill using what you know: neighbours, satellite. Split accumulated totals with care.", GOLD],
    ["MdFlood", "Weather-driven gaps", "Missing not at random (MNAR)", "The gauge overflows, or the road to it floods, in the heaviest storm.", "Never just drop it: that hides the extremes. Flag it and report it.", RED],
  ];
  mech.forEach(([ic, plainName, tech, ex, act, col], i) => {
    const x = X0 + i * (fw + 0.3);
    card(s, x, 1.55, fw, 5.1, { objectName: `mechanism ${plainName}` });
    badge(s, ic, i === 1 ? HEX.dk2 : W, x + 0.3, 1.8, 0.7, col, plainName);
    txt(s, plainName, { x: x + 0.3, y: 2.7, w: fw - 0.6, h: 0.8, fontSize: 21, bold: true, color: NAVY });
    txt(s, tech, { x: x + 0.3, y: 3.5, w: fw - 0.6, h: 0.35, fontSize: 12, color: SLATE });
    txt(s, ex, { x: x + 0.3, y: 3.95, w: fw - 0.6, h: 1.0, fontSize: 15 });
    card(s, x + 0.2, 5.05, fw - 0.4, 1.4, { fill: { color: WHITE }, shadow: shadow(), objectName: `action ${plainName}` });
    txt(s, act, { x: x + 0.4, y: 5.12, w: fw - 0.8, h: 1.26, fontSize: 14, bold: true, color: NAVY, valign: "middle" });
  });
  s.addNotes(
    "These are the three standard missing-data mechanisms from statistics, in meteorological terms. " +
    "The third is the dangerous one for rainfall verification: if gauges fail precisely during extreme events, dropping those days makes both the " +
    "observations and the forecast scores look calmer than reality. Ask participants for examples from their own network.");

  // ------------------------------------------------------------ 19 pipeline gaps
  s = content("Missing data", "How the SEWAA pipeline handles gaps today");
  ["If…", "the pipeline…", "so…"].forEach((t, i) => {
    const xs3 = [X0, X0 + 3.45, X0 + 9.1];
    txt(s, t, { x: xs3[i], y: 1.4, w: 3, h: 0.3, fontSize: 13, bold: true, color: SLATE });
  });
  const lanes = [
    ["MdCloudDownload", "An IFS file is missing or corrupt",
      "Tries three mirrors in turn (Oxford, megacorr, ICPAC data portal) and accepts a file only if it opens as valid NetCDF",
      "If all fail, no forecast is made for that date"],
    ["MdBlock", "A field contains NaNs (CHIRPS and RFE path)",
      "Marks a field more than 90% NaN as dead. Skips the date if tp, the climatology or over a third of fields are dead; otherwise fills NaNs with 0 and logs it",
      "28 Jan 2024: u700 and v700 all NaN — filled, logged, day still scored"],
    ["MdSatelliteAlt", "The observed truth has gaps",
      "Discards training patches with any invalid truth pixel; scores use NaN-aware averages",
      "Missing truth shrinks the sample; it is never invented"],
  ];
  lanes.forEach(([ic, trig, act, out], i) => {
    const y = 1.8 + i * 1.62;
    card(s, X0, y, 3.0, 1.42, { objectName: `trigger ${i + 1}` });
    badge(s, ic, W, X0 + 0.2, y + 0.42, 0.58, NAVY, `trigger ${i + 1}`);
    txt(s, trig, { x: X0 + 0.95, y: y + 0.1, w: 1.9, h: 1.22, fontSize: 15, bold: true, color: NAVY, valign: "middle" });
    arrow(s, X0 + 3.05, y + 0.71, X0 + 3.4, SLATE);
    card(s, X0 + 3.45, y, 5.2, 1.42, { fill: { color: BLUE, transparency: 88 }, objectName: `action ${i + 1}` });
    txt(s, act, { x: X0 + 3.65, y: y + 0.08, w: 4.8, h: 1.26, fontSize: 14, valign: "middle" });
    arrow(s, X0 + 8.7, y + 0.71, X0 + 9.05, SLATE);
    s.addText(out, { shape: S.ROUNDED_RECTANGLE, rectRadius: 0.12, x: X0 + 9.1, y, w: CW - 9.1, h: 1.42, fill: { color: NAVY },
      line: { type: "none" }, fontSize: 14, bold: true, color: WHITE, valign: "middle", margin: 10, objectName: `outcome ${i + 1}` });
  });
  s.addNotes(
    "Lane 1: run_forecast.py, IFS_SOURCES list and download_ifs_data(). It would rather make no forecast than one from a broken file. " +
    "Lane 2: sanitise_fcst_input() in data.py, called from forecast_date_MW.py, which runs the CHIRPS and RFE models. " +
    "Zero in normalized space equals the training mean for t2m and sp, and 'no signal' for the other fields. On 28 Jan 2024 only 2 of 13 fields were dead, " +
    "below the one-third limit, so the day was filled and still scored, with a warning in the log. " +
    "The IMERG path (forecast_date.py) does not call this check yet: a recommendation for operational use. " +
    "Lane 3: tfrecords_generator.py skips patches whose mask has any invalid pixel; evaluation.py uses NaN-aware CRPS (nanmean). FSS fills invalid truth with 0. " +
    "A missing climatology file is replaced by zero-filled channels with a warning.");

  // ------------------------------------------------------------ 20 station gaps
  s = content("Missing data", "Filling gauge gaps: match the method to the variable");
  const th = (t, col) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: col } } });
  const tr = (a, b, c) => [{ text: a, options: { bold: true, color: NAVY } }, b, c];
  s.addTable([
    [th("Situation", NAVY), th("Do", GREEN), th("Avoid", RED)],
    tr("Temperature: one or two missing days", "Linear interpolation in time", "Stretching it across long gaps"),
    tr("Rainfall: one isolated missing day", "Estimate from neighbouring gauges (inverse-distance or ratio method); flag as estimated", "Interpolating in time: rain switches on and off"),
    tr("Rainfall: few gauges nearby", "Use the bias-corrected IMERG or CHIRPS value for that day; flag it", "Filling with the long-term mean: it erases the extremes"),
    tr("A station missing more than ~20% of a season", "Leave it out of that season's scores", "Quietly mixing filled and observed values"),
    tr("Observations used for verification", "Never fill: score only where a value was observed", "Any imputation of the reference"),
  ], { x: X0, y: 1.55, w: CW, colW: [3.4, 4.6, 4.133], rowH: [0.5, 0.82, 0.82, 0.82, 0.82, 0.82], fontSize: 15, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.05, 0.12, 0.05, 0.12] });
  txt(s, "The 20% cut-off is a common rule of thumb, not a standard: agree one for this validation and write it down.",
    { x: X0, y: 6.3, w: CW, h: 0.4, fontSize: 13, italic: true, color: SLATE });
  s.addNotes(
    "Temperature is smooth in time, so short gaps can be interpolated. Rainfall is intermittent: interpolating between a wet day and a dry day invents drizzle. " +
    "For rain, borrow from space (neighbours, satellite) rather than from time, and always mark the value as estimated. " +
    "The most important row is the last: the observations used to score the cGAN must never be filled, or we are partly scoring our own gap-filling method.");

  // ------------------------------------------------------------ 21 common mask
  s = content("Missing data", "Missing data shapes the scores you will compute");
  s.addShape(S.OVAL, { x: 0.9, y: 1.85, w: 3.9, h: 3.9, fill: { color: BLUE, transparency: 72 }, line: { color: BLUE, width: 1.5 }, objectName: "forecast set" });
  s.addShape(S.OVAL, { x: 3.4, y: 1.85, w: 3.9, h: 3.9, fill: { color: GREEN, transparency: 72 }, line: { color: GREEN, width: 1.5 }, objectName: "observation set" });
  txt(s, [{ text: "Forecast", options: { bold: true, breakLine: true } }, { text: "only: not scored" }], { x: 1.2, y: 3.45, w: 1.9, h: 0.7, fontSize: 14, color: NAVY });
  txt(s, [{ text: "Observation", options: { bold: true, breakLine: true } }, { text: "only: not scored" }], { x: 5.3, y: 3.45, w: 1.9, h: 0.7, fontSize: 14, color: NAVY, align: "right" });
  txt(s, [{ text: "Scored", options: { breakLine: true } }, { text: "pairs" }], { x: 3.45, y: 3.35, w: 1.3, h: 0.9, fontSize: 18, bold: true, color: NAVY, align: "center", valign: "middle" });
  txt(s, "Both exist and passed QC", { x: 2.6, y: 5.9, w: 3.0, h: 0.35, fontSize: 13, italic: true, color: SLATE, align: "center" });
  const mrules = [
    ["MdCompareArrows", "Score matched pairs only", "A station-day counts only if both the forecast and the observation exist and passed QC"],
    ["MdDescription", "Report coverage with every score", "Stations used, days used, and the share of possible pairs"],
    ["MdInsights", "Check each rainy season", "March–May and September–December can have very different coverage"],
  ];
  mrules.forEach(([ic, h, t], i) => {
    const y = 1.55 + i * 1.25;
    badge(s, ic, W, 7.95, y + 0.05, 0.58, BLUE, h);
    txt(s, [{ text: h, options: { bold: true, fontSize: 17, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 14 } }],
      { x: 8.75, y, w: XR - 8.75, h: 1.15 });
  });
  card(s, 7.95, 5.4, XR - 7.95, 1.25, { fill: { color: GOLD, transparency: 70 }, objectName: "day 3 bridge" });
  txt(s, "Tomorrow, Day 3: Bias, MAE, RMSE, Pearson correlation and CRPS, all computed on these matched pairs.",
    { x: 8.2, y: 5.4, w: XR - 8.45, h: 1.25, fontSize: 15, bold: true, color: NAVY, valign: "middle" });
  s.addNotes(
    "This bridges to Day 3's verification sessions. If forecast and observation sets are masked differently, two scores computed on 'the same period' " +
    "are not comparable. Always state N with a score. Rwanda's main rainy seasons are March-May and September-December; coverage can differ between them " +
    "(e.g. access problems in the wettest months), which feeds straight back into the 'missing because of the weather' risk.");

  // ------------------------------------------------------------ section 5
  s = divider("Practice and wrap-up", "05", "Hands-on", "Four short exercises on real files");
  s.addNotes("About 35 minutes including questions. Pair participants so each pair has at least one Python user.");

  // ------------------------------------------------------------ 22 exercises
  s = content("Practice and wrap-up", "Four exercises, one per idea");
  const ex = [
    ["Check an IFS file", "Does it open? How many valid times? What share of each field is NaN?", "IFS_<date>_00Z.nc with xarray"],
    ["Normalize and inspect", "Apply FCSTNorm2018.pkl and confirm every channel is of order 1", "data.py → load_fcst_operational()"],
    ["QC a Rwanda gauge record", "Decode missing codes, then flag gross errors, persistence and buddy failures", "Meteo Rwanda daily station data with pandas"],
    ["Line up gauge, cell and window", "Find the station's 0.1° cell, sum to 06–06 UTC, compare with IMERG and the cGAN ensemble", "cGAN output GAN_<date>_00Z_v<lead>.nc"],
  ];
  const ew = (CW - 0.3) / 2, eh2 = 2.4;
  ex.forEach(([h, b, u], i) => {
    const x = X0 + (i % 2) * (ew + 0.3), y = 1.5 + Math.floor(i / 2) * (eh2 + 0.3);
    card(s, x, y, ew, eh2, { objectName: `exercise ${i + 1}` });
    numDot(s, i + 1, x + 0.3, y + 0.3, 0.7, GOLD, NAVY, 22);
    txt(s, h, { x: x + 1.25, y: y + 0.3, w: ew - 1.5, h: 0.5, fontSize: 19, bold: true, color: NAVY });
    txt(s, b, { x: x + 1.25, y: y + 0.85, w: ew - 1.5, h: 0.85, fontSize: 15 });
    txt(s, [{ text: "Uses: ", options: { bold: true } }, { text: u }], { x: x + 1.25, y: y + 1.8, w: ew - 1.5, h: 0.4, fontSize: 13, color: SLATE });
  });
  s.addNotes(
    "Exercise 1 and 2 use the starter script on the next slide. Exercise 3 uses whatever daily series Meteo Rwanda can share for the session " +
    "(one or two stations is enough). Exercise 4 prepares this afternoon's practical (running and testing the cGAN) and Day 3's verification.");

  // ------------------------------------------------------------ 23 code
  s = content("Practice and wrap-up", "A starter QC script for one IFS file");
  const code = [
    "import pickle",
    "import numpy as np",
    "import xarray as xr",
    "",
    "ds = xr.open_dataset(\"IFS_20261130_00Z.nc\")",
    "print(\"valid times:\", ds[\"valid_time\"].size)",
    "",
    "for f in [\"tp\", \"cp\", \"t2m\", \"sp\", \"u700\", \"v700\"]:",
    "    x = ds[f + \"_ensemble_mean\"].values",
    "    print(f, \"NaN %.1f%%\" % (100 * np.isnan(x).mean()),",
    "          \"min %.3g max %.3g\" % (np.nanmin(x), np.nanmax(x)))",
    "",
    "tp = ds[\"tp_ensemble_mean\"].values",
    "cp = ds[\"cp_ensemble_mean\"].values",
    "print(\"cells with cp > tp:\", int((cp > tp + 1e-6).sum()))",
    "",
    "norm = pickle.load(open(\"FCSTNorm2018.pkl\", \"rb\"))",
    "t = ds[\"t2m_ensemble_mean\"].values",
    "z = (t - norm[\"t2m\"][\"mean\"]) / norm[\"t2m\"][\"std\"]",
    "print(\"t2m normalized: %.2f to %.2f\" % (np.nanmin(z), np.nanmax(z)))",
  ];
  card(s, X0, 1.5, 8.6, 5.2, { fill: { color: NAVY }, objectName: "code panel" });
  s.addText(code.map((l, i) => ({ text: l === "" ? " " : l, options: { breakLine: i < code.length - 1 } })), {
    isTextBox: true, x: X0 + 0.25, y: 1.62, w: 8.15, h: 4.98, fontFace: "Courier New", fontSize: 14, color: WHITE, valign: "top", margin: 0, lineSpacingMultiple: 0.98,
  });
  const notesCode = [
    ["Integrity", "Does the file open, and with every valid time?"],
    ["Missing and range", "NaN share, minimum and maximum of each field"],
    ["Consistency", "Convective rain must never exceed total rain"],
    ["Normalization", "t2m should land within roughly −5 … +5"],
  ];
  notesCode.forEach(([h, t], i) => {
    const y = 1.55 + i * 1.28;
    numDot(s, i + 1, 9.5, y, 0.5, GOLD, NAVY, 14);
    txt(s, [{ text: h, options: { bold: true, fontSize: 16, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 14 } }],
      { x: 10.15, y: y - 0.03, w: XR - 10.15, h: 1.15 });
  });
  s.addNotes(
    "Blocks map to the numbers on the right: lines 5-6 integrity; the loop is missing values and range; the cp/tp line is a consistency check; " +
    "the last block applies the t2m z-score with the model's own constants. Variable names follow the operational file read by forecast_date.py " +
    "(<field>_ensemble_mean). FCSTNorm2018.pkl is in datasets/imerg/24h/ in the repository. Tested on a synthetic file with the same structure.");

  // ------------------------------------------------------------ 24 takeaways
  s = content("Practice and wrap-up", "Five things to take away");
  const take = [
    ["Check before you train or verify", "Integrity, range, consistency, time and space"],
    ["Match grid, units and window", "0.1° cells, mm/h, 06–06 UTC: before any comparison"],
    ["Normalize with the model's own constants", "FCSTNorm2018.pkl, never recomputed on new data"],
    ["Ask why data is missing before filling it", "And never fill the truth you verify against"],
    ["Flag and log every change", "So tomorrow's scores can be trusted and repeated"],
  ];
  take.forEach(([h, t], i) => {
    const y = 1.5 + i * 1.03;
    numDot(s, i + 1, X0, y + 0.1, 0.62, NAVY, WHITE, 20);
    txt(s, [{ text: h, options: { bold: true, fontSize: 19, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 15, color: SLATE } }],
      { x: X0 + 0.9, y, w: 6.9, h: 0.95 });
  });
  card(s, 8.6, 1.5, XR - 8.6, 5.15, { fill: { color: NAVY }, objectName: "checklist" });
  txt(s, "Before any input reaches the cGAN", { x: 8.9, y: 1.75, w: XR - 9.2, h: 0.75, fontSize: 17, bold: true, color: GOLD });
  ["File opens; all valid times present", "No NaN; values physically possible", "Units: mm/h, W m⁻², K, Pa", "Inputs of order 1 after normalization", "Coverage reported with every score"].forEach((t, i) => {
    const y = 2.65 + i * 0.78;
    s.addImage({ data: ICON[`MdCheckCircle-${HEX.accent6}`], x: 8.9, y: y + 0.04, w: 0.4, h: 0.4, altText: "check" });
    txt(s, t, { x: 9.45, y, w: XR - 9.65, h: 0.5, fontSize: 15, color: WHITE, valign: "middle" });
  });
  s.addNotes("Close the explanation part here and move to questions, then the exercises.");

  // ------------------------------------------------------------ 25 closing
  s = pres.addSlide({ masterName: "TITLE", sectionTitle: "Practice and wrap-up" });
  s.addText("Questions and discussion", { placeholder: "kicker" });
  s.addText("Thank you  ·  Murakoze", { placeholder: "title" });
  s.addText("Next, at 14:00: practical session on running and testing the cGAN model", { placeholder: "subtitle" });
  s.addText([
    { text: "Joel Nyongesa", options: { fontSize: 22, bold: true, breakLine: true } },
    { text: "Data Scientist  ·  ICPAC", options: { fontSize: 14, color: MIST, breakLine: true } },
    { text: "Code: github.com/icpac-igad/SEWAA-forecasts", options: { fontSize: 14, color: MIST } },
  ], { placeholder: "presenter" });
  s.addNotes("Thank the participants. Collect any QC rules or thresholds Meteo Rwanda already uses; they belong in the workshop report and the operationalization roadmap.");

  await pres.writeFile({ fileName: OUT });
  await applyTheme(OUT, THEME);
  console.log("wrote", OUT);
}

build().catch((e) => { console.error(e); process.exit(1); });
