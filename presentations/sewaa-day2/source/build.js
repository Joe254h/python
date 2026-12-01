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
    "Good morning. Thank you to Meteo Rwanda for hosting us. " +
    "This morning's first session looked at which data we have. This session is about making that data trustworthy before the cGAN uses it. " +
    "The message of the whole session is simple: the model can only be as good as the data we give it.");

  // ------------------------------------------------------------ 2 agenda
  s = content(OPEN, "Today's session at a glance");
  const agenda = [
    ["10:30", "Why good data matters", "10 min"],
    ["10:40", "Checking data quality", "30 min"],
    ["11:10", "Preparing the data", "25 min"],
    ["11:35", "Putting data on one scale", "25 min"],
    ["12:00", "Dealing with missing data", "25 min"],
    ["12:25", "Hands-on and questions", "35 min"],
  ];
  const colW = CW / 6;
  s.addShape(S.LINE, { x: X0 + 0.25, y: 1.85, w: colW * 5, h: 0, line: { color: "C9D5DE", width: 2 } });
  agenda.forEach(([t, topic, dur], i) => {
    const x = X0 + i * colW;
    numDot(s, i + 1, x, 1.6, 0.5, i === 5 ? GOLD : NAVY, i === 5 ? NAVY : WHITE, 14);
    txt(s, t, { x, y: 2.3, w: colW - 0.2, h: 0.4, fontSize: 18, bold: true, color: NAVY });
    txt(s, topic, { x, y: 2.72, w: colW - 0.25, h: 1.0, fontSize: 16 });
    txt(s, dur, { x, y: 3.75, w: colW - 0.2, h: 0.3, fontSize: 12, color: SLATE });
  });
  txt(s, "By 13:00 you will be able to", { x: X0, y: 4.4, w: 6, h: 0.4, fontSize: 18, bold: true, color: NAVY });
  const outcomes = [
    ["MdFactCheck", "Spot bad data in forecast files and station records"],
    ["MdTransform", "Explain how data is prepared before the cGAN uses it"],
    ["MdHelpOutline", "Decide what to do when data is missing"],
  ];
  const ow = (CW - 0.6) / 3;
  outcomes.forEach(([ic, t], i) => {
    const x = X0 + i * (ow + 0.3);
    card(s, x, 4.95, ow, 1.7, { objectName: `outcome ${i + 1}` });
    badge(s, ic, W, x + 0.25, 5.2, 0.6, BLUE, `outcome ${i + 1}`);
    txt(s, t, { x: x + 1.05, y: 5.2, w: ow - 1.3, h: 1.25, fontSize: 16 });
  });
  s.addNotes(
    "We have two and a half hours. About two hours of explanation and discussion, then 35 minutes of hands-on work. " +
    "Please ask questions at any time. You know your stations better than any model does.");

  // ------------------------------------------------------------ 3 why
  s = content(OPEN, "The cGAN learns from the data we give it");
  txt(s, "The cGAN learns by comparing IFS forecasts with the rain that really fell. If the data is wrong, it learns the wrong lesson — and repeats it in every forecast.",
    { x: X0, y: 1.55, w: 5.75, h: 1.9, fontSize: 22, bold: true, color: NAVY });
  [["MdSchool", "Like a student learning from a textbook with wrong answers"],
   ["MdBlock", "One broken input map can spoil all 1,000 rain maps it produces"],
   ["MdFactCheck", "We can only judge the model fairly if the observations are right"]].forEach(([ic, t], i) => {
    const y = 3.7 + i * 0.95;
    badge(s, ic, W, X0, y, 0.55, i === 1 ? RED : BLUE, `why ${i + 1}`);
    txt(s, t, { x: X0 + 0.8, y: y + 0.02, w: 4.95, h: 0.75, fontSize: 16, valign: "middle" });
  });
  const stats = [
    ["26", "input maps", "13 IFS weather fields, each as an average and a spread"],
    ["2", "fixed maps", "height of the land, and land or water"],
    ["198", "Rwanda grid boxes", "each box is about 11 km wide"],
    ["1,000", "rain maps", "made for every forecast"],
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
    "The cGAN is a machine-learning model. It looks at many past IFS forecasts next to the rain that was actually observed, and learns how the two are related. " +
    "If the observed rain it learns from is wrong, it learns the wrong relationship. " +
    "For each forecast it reads 26 input maps and 2 fixed maps, and it produces 1,000 possible rain maps. " +
    "So one bad input map does not spoil one forecast. It spoils all 1,000.");

  // ------------------------------------------------------------ 4 data families
  s = content(OPEN, "Three kinds of data feed the model");
  const fams = [
    ["MdCloudDownload", "Forecast inputs", "ECMWF IFS ensemble", [
      "50 slightly different runs of the same forecast, summarised as an average and a spread",
      "13 weather fields: rain, temperature, pressure, water vapour, cloud, sunshine and wind",
      "A value every 6 hours from the 00 UTC run"]],
    ["MdTerrain", "Fixed maps", "The same for every forecast", [
      "Height of the land",
      "Where there is land and where there is water",
      "They tell the model where mountains and lakes are"]],
    ["MdSatelliteAlt", "Observed rain", "Used to teach and to check", [
      "IMERG satellite rainfall: every 6 hours and daily",
      "CHIRPS and RFE: daily rainfall",
      "Each one gives a slightly different cGAN"]],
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
  txt(s, "This week, Meteo Rwanda's station records are the independent check on all three.",
    { x: X0 + 0.3, y: 6.13, w: CW - 0.6, h: 0.58, fontSize: 16, bold: true, color: NAVY, valign: "middle" });
  s.addNotes(
    "Three kinds of data go into the model. First, the ECMWF IFS ensemble forecast: 50 runs, which we summarise as their average and how much they disagree. " +
    "Second, two fixed maps: the height of the land, and where land and water are. " +
    "Third, observed rain from satellites: IMERG, CHIRPS and RFE. The model learns from these and is checked against them. " +
    "Your station data was not used to train the model, so this week it is the fairest independent check we have. " +
    "If asked for the field names: tp, cp, t2m, sp, ssr, mcc, tcw, tcwv, tclw, tciw, tcrw, u700, v700; the 6-hourly model also uses CAPE.");

  // ------------------------------------------------------------ 5 pipeline
  s = content(OPEN, "From forecast file to rain map: where today fits");
  const steps = ["Get the files", "Check quality", "Combine into one day", "Fix the units",
    "Put on one scale", "Add the fixed maps", "cGAN makes rain maps", "Convert back to mm/h"];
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
    altText: "SEWAA cGAN pipeline: IFS forecast variables, fixed maps and noise go to the generator; the discriminator compares generated rain maps with observations" });
  txt(s, "Figure: how the cGAN works, from the SEWAA-forecasts project", { x: X0, y: 6.5, w: 7.9, h: 0.3, fontSize: 11, color: SLATE });
  txt(s, "Inside step 7", { x: 9.0, y: 3.45, w: 3.73, h: 0.4, fontSize: 18, bold: true, color: NAVY });
  s.addText(bullets([
    "One part (the generator) draws rain maps from the forecast",
    "Another part (the discriminator) compares them with real observed rain",
    "So the observations decide what “realistic” looks like: bad observations make a bad model",
  ]), { isTextBox: true, x: 9.0, y: 3.95, w: 3.73, h: 2.8, fontSize: 15, color: INK, valign: "top", margin: 0 });
  s.addNotes(
    "This is the whole journey from a forecast file to a rain map. Today we cover steps 2 to 5, shown in dark blue. " +
    "Inside step 7, two parts of the model compete: one draws rain maps, the other tries to tell them apart from real observed rain. " +
    "That is why the quality of the observations matters so much. " +
    "If asked where in the code: step 1 is run_forecast.py; steps 3 to 6 are data.py and forecast_date.py; step 8 is denormalise() in data.py.");

  // ------------------------------------------------------------ section 1
  s = divider("Quality control", "01", "Checking data quality", "Catch bad data before the model learns from it");
  s.addNotes("About 30 minutes. What goes wrong, five simple questions to ask of any data, and a way to flag problems at Rwanda's rain gauges.");

  // ------------------------------------------------------------ 6 what goes wrong
  s = content("Quality control", "What goes wrong with weather data");
  const wrong = [
    ["MdCloudDownload", "Forecast files", [
      "The file is only half downloaded", "Some forecast hours are missing", "Some values in a map are empty",
      "Tiny negative rain values, which are impossible"],
      "Real case: on 28 January 2024 both wind maps arrived completely empty."],
    ["MdSatelliteAlt", "Satellite rainfall", [
      "No values over lakes, sea and map edges", "Different units: mm per hour or mm per day",
      "Larger errors over mountains", "Early, late and final versions differ"],
      "Satellite rain is also an estimate. Check it against gauges, especially on high ground."],
    ["MdSensors", "Rain gauges", [
      "Missing days written as −99 or 9999", "A broken sensor repeating one value", "Typing mistakes",
      "Stations read at different times"],
      "A gauge read at 8 am covers 8 am to 8 am. Every station must use the same day."],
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
    "Problems come from all three sources. Forecast files can arrive broken or incomplete. In January 2024, for example, both wind maps arrived empty. " +
    "Satellite rainfall has gaps over water and can be wrong over mountains, which matters a lot for Rwanda. " +
    "Gauges have their own problems: missing-value codes, stuck sensors, typing errors, and different reading times. " +
    "Question for the room: which of these do you see most often in your network?");

  // ------------------------------------------------------------ 7 five checks
  s = content("Quality control", "Five simple questions to ask of any data");
  const hdr = (t) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY } } });
  const stat = (t, fill, transp) => ({ text: t, options: { bold: true, color: NAVY, fill: { color: fill, transparency: transp } } });
  const rows = [
    [hdr("Question"), hdr("What it means"), hdr("Example"), hdr("Done by the SEWAA code?")],
    [{ text: "1  Is it complete?", options: { bold: true, color: NAVY } }, "Does the file open, with every forecast hour?",
      "Count the forecast hours in the file", stat("Yes", GREEN, 75)],
    [{ text: "2  Is it possible?", options: { bold: true, color: NAVY } }, "Could this value really happen?",
      "Rain cannot be negative; cloud cover stays between 0 and 100%", stat("Partly: negative rain is set to 0", GOLD, 60)],
    [{ text: "3  Does it agree with itself?", options: { bold: true, color: NAVY } }, "Do related values make sense together?",
      "Showery rain cannot be more than total rain", stat("Not yet: recommended", SLATE, 85)],
    [{ text: "4  Is the change believable?", options: { bold: true, color: NAVY } }, "Does it jump, or freeze, over time?",
      "Sudden spikes; the same value for days", stat("Not yet: for gauges", SLATE, 85)],
    [{ text: "5  Does it agree with neighbours?", options: { bold: true, color: NAVY } }, "Is it close to nearby stations?",
      "Compare with nearby gauges and the satellite", stat("Not yet: for gauges", SLATE, 85)],
  ];
  s.addTable(rows, { x: X0, y: 1.55, w: CW, colW: [2.65, 3.0, 3.95, 2.533], rowH: [0.5, 0.82, 0.82, 0.82, 0.82, 0.82],
    fontSize: 15, color: INK, valign: "middle", border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.05, 0.1, 0.05, 0.1] });
  txt(s, "The code already answers question 1 and part of question 2. Questions 3 to 5 are what we can add together for Rwanda.",
    { x: X0, y: 6.3, w: CW, h: 0.4, fontSize: 14, italic: true, color: SLATE });
  s.addNotes(
    "Five questions, from the simplest to the most detailed. Is the file complete? Is the value possible? Do related values agree? " +
    "Is the change over time believable? Does it agree with its neighbours? " +
    "The SEWAA code already checks that files are complete, and it sets impossible negative rain to zero. " +
    "The last three are where Meteo Rwanda's knowledge of its stations can make the biggest difference. " +
    "If asked where in the code: file checks are in run_forecast.py; negative values are set to zero in data.py and forecast_date.py. " +
    "Example 3 in technical terms: convective precipitation (cp) is part of total precipitation (tp), so cp can never be bigger than tp.");

  // ------------------------------------------------------------ 8 flags
  s = content("Quality control", "Flag, don't delete: checking Rwanda's rain gauges");
  card(s, X0, 1.55, 4.1, 5.1, { objectName: "flag scale" });
  txt(s, "Flag scale", { x: X0 + 0.3, y: 1.75, w: 3.5, h: 0.4, fontSize: 18, bold: true, color: NAVY });
  [["0", "Good", "passed every check", GREEN], ["1", "Suspect", "check before using", GOLD],
   ["2", "Wrong", "do not use in scores", RED], ["9", "Missing", "no value recorded", SLATE]].forEach(([n, l, d, col], i) => {
    const y = 2.4 + i * 1.0;
    s.addText(n, { shape: S.ROUNDED_RECTANGLE, rectRadius: 0.08, x: X0 + 0.3, y, w: 0.65, h: 0.65, fill: { color: col },
      line: { type: "none" }, fontSize: 22, bold: true, color: i === 1 ? NAVY : WHITE, align: "center", valign: "middle", margin: 0 });
    txt(s, [{ text: l, options: { bold: true, fontSize: 17, color: NAVY, breakLine: true } }, { text: d, options: { fontSize: 14, color: SLATE } }],
      { x: X0 + 1.15, y: y - 0.02, w: 2.8, h: 0.7 });
  });
  const rules = [
    ["MdHelpOutline", "Missing codes", "Turn −99, −999 and 9999 into blanks; flag 9"],
    ["MdWarningAmber", "Impossible or extreme", "Below 0 mm, or wetter than the station's wettest day ever: flag 1 and check"],
    ["MdHistory", "Stuck value", "The same rain amount three or more days in a row: flag 1"],
    ["MdPlace", "Neighbours disagree", "0 mm, while three nearby gauges (within about 25 km) and the satellite show more than 10 mm: flag 1"],
    ["MdSchedule", "Same reading time", "Every daily total should run from 8 am to 8 am local time (06–06 UTC)"],
  ];
  rules.forEach(([ic, h, t], i) => {
    const y = 1.55 + i * 0.97;
    badge(s, ic, W, 5.05, y + 0.08, 0.55, BLUE, h);
    txt(s, [{ text: h, options: { bold: true, fontSize: 16, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 15 } }],
      { x: 5.85, y, w: XR - 5.85, h: 0.9 });
  });
  txt(s, "These are starting values. Adjust them using Meteo Rwanda's knowledge of each station.",
    { x: 5.05, y: 6.35, w: XR - 5.05, h: 0.35, fontSize: 12, italic: true, color: SLATE });
  s.addNotes(
    "The main rule: never delete an observation. Keep the original value and add a flag beside it, so anyone can see what was changed and why. " +
    "Four flags are enough: good, suspect, wrong, missing. " +
    "The thresholds on the right are suggestions to start with. 25 km and 10 mm suit a dense network; Meteo Rwanda should adjust them. " +
    "On reading time: Rwanda is UTC+2, so 06 UTC is 8 am local time. The cGAN forecast day also runs from 06 to 06 UTC.");

  // ------------------------------------------------------------ section 2
  s = divider("Preprocessing", "02", "Preparing the data", "Same grid, same units, same day — before we compare anything");
  s.addNotes("About 25 minutes. How the 6-hourly forecast becomes one day, fixing units, and lining everything up on one map and one clock.");

  // ------------------------------------------------------------ 9 aggregation
  s = content("Preprocessing", "Step 1: turn 6-hourly forecasts into one day");
  const hx = (h) => 2.45 + h * 0.235; // hours -> x
  txt(s, [{ text: "Amounts", options: { bold: true, fontSize: 16, color: NAVY, breakLine: true } }, { text: "rain, sunshine", options: { fontSize: 14, color: SLATE } }],
    { x: X0, y: 1.6, w: 1.75, h: 0.7 });
  for (let k = 0; k < 4; k++) {
    s.addText("6 h", { shape: S.ROUNDED_RECTANGLE, rectRadius: 0.06, x: hx(6 * k) + 0.03, y: 1.6, w: 6 * 0.235 - 0.06, h: 0.65,
      fill: { color: BLUE }, line: { type: "none" }, fontSize: 18, bold: true, color: WHITE, align: "center", valign: "middle", margin: 0 });
  }
  txt(s, [{ text: "Snapshots", options: { bold: true, fontSize: 16, color: NAVY, breakLine: true } }, { text: "everything else", options: { fontSize: 14, color: SLATE } }],
    { x: X0, y: 2.85, w: 1.75, h: 0.7 });
  s.addShape(S.LINE, { x: hx(0), y: 3.45, w: hx(24) - hx(0), h: 0, line: { color: NAVY, width: 2 } });
  ["half", "full", "full", "full", "half"].forEach((wt, k) => {
    const cx = hx(6 * k);
    s.addShape(S.OVAL, { x: cx - 0.16, y: 3.29, w: 0.32, h: 0.32, fill: { color: GREEN }, line: { color: WHITE, width: 1.5 } });
    txt(s, wt, { x: cx - 0.4, y: 2.8, w: 0.8, h: 0.4, fontSize: 16, bold: true, color: GREEN, align: "center" });
    txt(s, `+${6 * k} h`, { x: cx - 0.4, y: 3.7, w: 0.8, h: 0.3, fontSize: 12, color: SLATE, align: "center" });
  });
  card(s, 8.85, 1.55, XR - 8.85, 1.15, { objectName: "rule amounts" });
  txt(s, [{ text: "Amounts: average the four 6-hour pieces", options: { bold: true, color: NAVY, breakLine: true } },
    { text: "Each piece counts the same." }], { x: 9.1, y: 1.68, w: XR - 9.3, h: 0.9, fontSize: 16 });
  card(s, 8.85, 2.85, XR - 8.85, 1.15, { objectName: "rule snapshots" });
  txt(s, [{ text: "Snapshots: average five snapshots", options: { bold: true, color: NAVY, breakLine: true } },
    { text: "The two at the edges of the day count half." }], { x: 9.1, y: 2.98, w: XR - 9.3, h: 0.9, fontSize: 16 });
  card(s, X0, 4.35, CW, 1.35, { fill: { color: WHITE }, line: { color: "D5DEE6", width: 1 }, shadow: shadow(), objectName: "spread rule" });
  badge(s, "MdFunctions", HEX.dk2, X0 + 0.3, 4.7, 0.65, GOLD, "spread");
  txt(s, [{ text: "The spread keeps its full size", options: { bold: true, fontSize: 18, color: NAVY, breakLine: true } },
    { text: "The spread shows how much the 50 runs disagree. It is combined so that the forecast does not look more certain than it really is.", options: { fontSize: 15 } }],
    { x: X0 + 1.2, y: 4.55, w: CW - 1.5, h: 1.0, valign: "middle" });
  badge(s, "MdSchedule", W, X0, 6.0, 0.45, SLATE, "why one day");
  txt(s, "Why: the daily cGAN needs one value per grid box for the whole 24-hour day.",
    { x: X0 + 0.65, y: 6.0, w: CW - 0.7, h: 0.45, fontSize: 15, color: SLATE, valign: "middle" });
  s.addNotes(
    "IFS gives us a value every 6 hours, but the daily cGAN needs one value for the day. " +
    "Rain and sunshine are amounts that build up over each 6 hours, so we average the four pieces. " +
    "Temperature, pressure, wind and cloud are snapshots at an instant, so we average five snapshots, and the two at the edges count half because they sit on the boundary of the day. " +
    "The spread is how much the 50 ensemble runs disagree. It is combined carefully so the forecast does not look more confident than it is. " +
    "If asked for the technical detail: amounts use the mean of the four steps; snapshots use the trapezium rule; spread is the square root of the mean variance. " +
    "Code: load_fcst() in data.py and forecast_date.py.");

  // ------------------------------------------------------------ 10 units
  s = content("Preprocessing", "Step 2: fix the units");
  const uh = (t) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY } } });
  const urow = (a, b, c, d) => [{ text: a, options: { bold: true, color: NAVY } }, b, c, d];
  s.addTable([
    [uh("What"), uh("Arrives as"), uh("The model needs"), uh("What we do")],
    urow("Forecast rain", "metres per 6 hours", "mm per hour", "× 1,000, then ÷ 6"),
    urow("Sunshine", "energy per 6 hours", "energy per second (W m⁻²)", "÷ 21,600 (seconds in 6 hours)"),
    urow("Values that can't be negative", "tiny negatives from re-gridding", "0 or more", "set negatives to 0"),
    urow("CHIRPS and RFE rain", "mm per day, blank over water", "mm per hour, 0 over water", "÷ 24; blanks become 0"),
    urow("IMERG rain", "mm per hour", "mm per hour", "nothing to do"),
    urow("Height of the land", "metres", "a small number", "÷ 10,000"),
  ], { x: X0, y: 1.55, w: CW, colW: [3.05, 3.2, 2.85, 3.033], rowH: 0.6, fontSize: 15, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.05, 0.12, 0.05, 0.12] });
  card(s, X0, 5.95, CW, 0.75, { fill: { color: GOLD, transparency: 70 }, objectName: "units warning" });
  badge(s, "MdWarningAmber", HEX.dk2, X0 + 0.2, 6.05, 0.55, WHITE, "units warning");
  txt(s, "An easy mistake: a 24 mm day read as 24 mm per hour becomes a 576 mm day.",
    { x: X0 + 0.95, y: 5.95, w: CW - 1.1, h: 0.75, fontSize: 16, bold: true, color: NAVY, valign: "middle" });
  s.addNotes(
    "Every source must be in the same units before we compare. IFS gives rain in metres, so we turn it into millimetres per hour. " +
    "CHIRPS and RFE give millimetres per day, so we divide by 24. " +
    "The warning at the bottom is the most common mistake: mixing mm per day and mm per hour makes rain 24 times too big. " +
    "Question for the room: which units does Meteo Rwanda's daily rain archive use? " +
    "If asked where in the code: forecast_date.py for the forecast fields; dataset_config.py for CHIRPS and RFE.");

  // ------------------------------------------------------------ 11 grid & clock
  s = content("Preprocessing", "Step 3: one map and one clock for everything");
  s.addImage({ path: A("rwanda_elev_grid.png"), x: X0, y: 1.42, w: 5.0 * 1.3874, h: 5.0,
    altText: "Height of the land in Rwanda on the cGAN grid, with province boundaries, Kigali and Huye marked" });
  txt(s, "Rwanda's land height as the cGAN sees it: each square is one grid box", { x: X0, y: 6.47, w: 6.94, h: 0.3, fontSize: 11, color: SLATE });
  const gstats = [
    ["11 km", "the width of one grid box: a gauge measures one point, the model gives the average for a whole box"],
    ["198", "grid boxes cover Rwanda"],
    ["3,229 m", "the highest box in Rwanda, while Karisimbi is 4,507 m: the grid smooths the mountains"],
    ["8 am – 8 am", "the cGAN's forecast day in Rwanda time (06–06 UTC)"],
  ];
  gstats.forEach(([n, t], i) => {
    const y = 1.5 + i * 1.27;
    txt(s, n, { x: 7.9, y, w: 4.83, h: 0.52, fontSize: 28, bold: true, color: BLUE });
    txt(s, t, { x: 7.9, y: y + 0.52, w: 4.83, h: 0.66, fontSize: 15 });
  });
  s.addNotes(
    "This map is Rwanda as the cGAN sees it. Each square is one grid box, about 11 km wide. " +
    "Look at the mountains: the highest box is 3,229 m, but Karisimbi is 4,507 m. The grid smooths everything out. " +
    "So a gauge on a hilltop or in a valley can differ from its grid box even when the forecast is good. " +
    "That is not a model error; it is the difference between a point and an 11 km average. " +
    "Second point: the cGAN's day runs from 06 to 06 UTC, which is 8 am to 8 am in Rwanda. Station totals must cover the same day. " +
    "Huye is marked because of Friday's visit to the upper-air station. " +
    "Map source: the model's own elevation file, datasets/shared/elev.nc, on its 0.1 degree grid.");

  // ------------------------------------------------------------ section 3
  s = divider("Normalization", "03", "Putting data on one scale", "Like marking every exam out of 100, so the results can be compared");
  s.addNotes("About 25 minutes. Why we rescale, the four simple rules, a worked example for Kigali, and why rain is treated differently.");

  // ------------------------------------------------------------ 12 magnitudes
  s = content("Normalization", "Raw values are very different in size");
  const fields = ["Surface pressure", "Sunshine", "Temperature (2 m)", "Water vapour", "Wind (700 hPa)", "Rain rate", "Cloud cover"];
  const raw = [103549, 924.6, 322.0, 76.85, 34.59, 23.43, 1.0];
  const nrm = [1.57, 1.0, 4.18, 1.0, 1.0, 1.39, 1.0];
  s.addChart(pres.charts.BAR, [
    { name: "Biggest raw value (2018)", labels: fields, values: raw },
    { name: "Biggest value after rescaling", labels: fields, values: nrm },
  ], {
    x: X0, y: 1.45, w: 8.7, h: 4.95, barDir: "col", barGrouping: "clustered", chartColors: [HEX.accent5, HEX.accent2],
    valAxisLogScaleBase: 10, valAxisMinVal: 0.1, valAxisMaxVal: 1000000, valAxisLabelFormatCode: "#,##0.#",
    catAxisLabelColor: HEX.accent5, valAxisLabelColor: HEX.accent5, catAxisLabelFontSize: 13, valAxisLabelFontSize: 12,
    catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt",
    valGridLine: { color: "E3E9EE", size: 0.75 }, catGridLine: { style: "none" },
    showLegend: true, legendPos: "t", legendFontSize: 13, legendColor: HEX.dk1, legendFontFace: "+mn-lt", barGapWidthPct: 40,
  });
  txt(s, "Each step up the left axis is 10 times bigger. Values as stored in the model (pressure in Pa, temperature in K).",
    { x: X0, y: 6.45, w: 8.7, h: 0.3, fontSize: 11, color: SLATE });
  card(s, 9.65, 1.55, XR - 9.65, 4.85, { objectName: "magnitude callout" });
  txt(s, "100,000×", { x: 9.95, y: 1.8, w: 2.75, h: 1.0, fontSize: 48, bold: true, color: BLUE });
  txt(s, "Surface pressure (about 100,000 Pa) is 100,000 times bigger than cloud cover (0 to 1).",
    { x: 9.95, y: 2.9, w: XR - 10.25, h: 1.4, fontSize: 15 });
  txt(s, "Without rescaling, the model would only “hear” the biggest numbers. After rescaling, every field is between about 1 and 4.",
    { x: 9.95, y: 4.4, w: XR - 10.25, h: 1.8, fontSize: 15, bold: true, color: NAVY });
  s.addNotes(
    "The model reads all its inputs as plain numbers. Surface pressure is around 100,000 pascals; cloud cover is between 0 and 1. " +
    "If we fed these in as they are, the model would pay attention almost only to pressure, because its numbers are so big. " +
    "So we rescale every field to a similar size. It is like marking every exam out of 100 so the results can be compared. " +
    "The grey bars are the biggest raw values in the 2018 training data; the gold bars are after rescaling. " +
    "Source: the model's scaling file, FCSTNorm2018.pkl.");

  // ------------------------------------------------------------ 13 four rules
  s = content("Normalization", "Four simple rules, one for each kind of field");
  const rulesN = [
    ["MdWaterDrop", "Rain", "Squeeze the big values", "Forecast rain and observed rain", "A storm no longer drowns out light rain; 0 stays 0", BLUE],
    ["MdThermostat", "Pressure and temperature", "Compare with the usual value", "Surface pressure, 2 m temperature", "Shows how unusual today is", RED],
    ["MdLayers", "Water, cloud water, sunshine", "Divide by the largest value seen", "Fields that are never negative", "Everything ends up between 0 and 1", GREEN],
    ["MdAir", "Wind", "Divide by the strongest wind seen", "Wind at 700 hPa (east–west, north–south)", "Keeps the direction: from −1 to +1", NAVY],
  ];
  const rw = (CW - 0.3) / 2, rh = 2.15;
  rulesN.forEach(([ic, name, how, flds, why, col], i) => {
    const x = X0 + (i % 2) * (rw + 0.3), y = 1.5 + Math.floor(i / 2) * (rh + 0.3);
    card(s, x, y, rw, rh, { objectName: `rule ${name}` });
    badge(s, ic, W, x + 0.3, y + 0.3, 0.65, col, name);
    txt(s, name, { x: x + 1.2, y: y + 0.22, w: rw - 1.4, h: 0.45, fontSize: 19, bold: true, color: NAVY });
    txt(s, how, { x: x + 1.2, y: y + 0.7, w: rw - 1.4, h: 0.5, fontSize: 20, bold: true, color: col });
    txt(s, flds, { x: x + 1.2, y: y + 1.22, w: rw - 1.4, h: 0.35, fontSize: 15 });
    txt(s, why, { x: x + 1.2, y: y + 1.6, w: rw - 1.4, h: 0.4, fontSize: 14, color: SLATE });
  });
  txt(s, "Cloud cover and the land/water map are already between 0 and 1. Land height is divided by 10,000 m.",
    { x: X0, y: 6.3, w: CW, h: 0.4, fontSize: 15, italic: true, color: SLATE });
  s.addNotes(
    "Each kind of field gets a simple rule. Rain is squeezed so that one big storm does not drown out all the light rain; we will see how on the next slides. " +
    "Pressure and temperature are compared with their usual value, which shows how unusual today is. " +
    "Fields that are never negative, like water vapour and sunshine, are divided by the largest value seen. " +
    "Wind is divided by the strongest wind seen, keeping its direction. " +
    "If asked for the technical names: log10(1 + x) for rain; a z-score, (x − mean) / std, for pressure and temperature; x / max; and x / max(|min|, max) for wind.");

  // ------------------------------------------------------------ 14 worked example
  s = content("Normalization", "Example: one grid box near Kigali");
  const eh = (t) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY } } });
  const erow = (f, r, rule, v) => [{ text: f, options: { bold: true, color: NAVY } }, r, rule, { text: v, options: { bold: true, color: BLUE, align: "right" } }];
  s.addTable([
    [eh("Field"), eh("Raw value"), eh("What we do"), { text: "Result", options: { bold: true, color: WHITE, fill: { color: NAVY }, align: "right" } }],
    erow("Temperature", "293 K (about 20 °C)", "(293 − 298.36) ÷ 5.64", "−0.95"),
    erow("Pressure", "85,000 Pa (850 hPa)", "(85,000 − 94,920) ÷ 5,503", "−1.80"),
    erow("Water vapour", "35 kg m⁻²", "35 ÷ 76.85", "0.46"),
    erow("Wind", "8 m/s from the east", "−8 ÷ 34.59", "−0.23"),
    erow("Rain", "1.5 mm/h", "squeezed", "0.40"),
    erow("Land height", "1,550 m", "1,550 ÷ 10,000", "0.155"),
  ], { x: X0, y: 1.55, w: 7.9, colW: [1.6, 2.35, 2.75, 1.2], rowH: 0.62, fontSize: 15, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.05, 0.12, 0.05, 0.12] });
  txt(s, "Numbers from the model's own scaling file. Example values, not a real forecast.",
    { x: X0, y: 6.05, w: 7.9, h: 0.6, fontSize: 12, italic: true, color: SLATE });
  card(s, 8.85, 1.55, XR - 8.85, 5.1, { objectName: "number line" });
  txt(s, "Where they land", { x: 9.1, y: 1.7, w: 3.4, h: 0.4, fontSize: 17, bold: true, color: NAVY });
  const lx = 10.55, vy = (v) => 2.45 + (1 - v) * 1.15; // +1 at top, -2 at bottom
  s.addShape(S.LINE, { x: lx, y: vy(1), w: 0, h: vy(-2) - vy(1), line: { color: NAVY, width: 2 } });
  [1, 0, -1, -2].forEach((t) => {
    s.addShape(S.LINE, { x: lx - 0.1, y: vy(t), w: 0.2, h: 0, line: { color: NAVY, width: 1.5 } });
    txt(s, (t > 0 ? "+" : t < 0 ? "−" : "") + Math.abs(t), { x: lx - 0.75, y: vy(t) - 0.15, w: 0.5, h: 0.3, fontSize: 12, color: SLATE, align: "right" });
  });
  const pts = [["Water vapour 0.46", 0.46, "r"], ["Rain 0.40", 0.40, "l"], ["Land height 0.155", 0.155, "r"], ["Wind −0.23", -0.23, "r"], ["Temperature −0.95", -0.95, "r"], ["Pressure −1.80", -1.80, "r"]];
  pts.forEach(([label, v, side]) => {
    s.addShape(S.OVAL, { x: lx - 0.09, y: vy(v) - 0.09, w: 0.18, h: 0.18, fill: { color: BLUE }, line: { color: WHITE, width: 1 } });
    if (side === "r") txt(s, label, { x: lx + 0.2, y: vy(v) - 0.15, w: 1.95, h: 0.3, fontSize: 13, color: INK, valign: "middle" });
    else txt(s, label, { x: lx - 1.65, y: vy(v) - 0.15, w: 1.4, h: 0.3, fontSize: 13, color: INK, align: "right", valign: "middle" });
  });
  txt(s, "All six are now similar in size", { x: 9.1, y: 6.05, w: XR - 9.3, h: 0.4, fontSize: 15, bold: true, color: GREEN });
  s.addNotes(
    "Here is one grid box near Kigali, with made-up but realistic values. " +
    "Before rescaling, pressure is 85,000 and land height is 1,550: very different sizes. After rescaling, all six values lie between about −2 and +1. " +
    "Pressure comes out at −1.8 because Kigali is high up, so its pressure is lower than the average over the whole region. That is fine: the model was trained the same way. " +
    "The numbers used for each field (the averages, spreads and largest values) come from the model's own scaling file, FCSTNorm2018.pkl.");

  // ------------------------------------------------------------ 15 log transform
  s = content("Normalization", "Why rain gets “squeezed”");
  const xs = [], ys = [];
  for (let x = 0; x <= 100; x += 1) { xs.push(x); ys.push(Math.log10(1 + x)); }
  s.addChart(pres.charts.SCATTER, [{ name: "X", values: xs }, { name: "After squeezing", values: ys }], {
    x: X0, y: 1.45, w: 7.5, h: 5.0, chartColors: [HEX.accent1], lineSize: 3, lineDataSymbol: "none", showLegend: false,
    valAxisMinVal: 0, valAxisMaxVal: 2.2, valAxisMajorUnit: 0.5, catAxisMinVal: 0, catAxisMaxVal: 100, catAxisMajorUnit: 20,
    showValAxisTitle: true, valAxisTitle: "Value after squeezing", valAxisTitleFontSize: 13, valAxisTitleColor: HEX.accent5, valAxisTitleFontFace: "+mn-lt",
    showCatAxisTitle: true, catAxisTitle: "Rain rate (mm/h)", catAxisTitleFontSize: 13, catAxisTitleColor: HEX.accent5, catAxisTitleFontFace: "+mn-lt",
    catAxisLabelColor: HEX.accent5, valAxisLabelColor: HEX.accent5, catAxisLabelFontSize: 12, valAxisLabelFontSize: 12,
    catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt",
    valGridLine: { color: "E3E9EE", size: 0.75 }, catGridLine: { style: "none" },
  });
  const lh = (t, al) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY }, align: al } });
  s.addTable([
    [lh("Rain (mm/h)", "left"), lh("After squeezing", "right")],
    ...[[0, "0.00"], [1, "0.30"], [5, "0.78"], [10, "1.04"], [50, "1.71"], [100, "2.00"]].map(([a, b]) => [String(a), { text: b, options: { align: "right", bold: true, color: BLUE } }]),
  ], { x: 8.5, y: 1.55, w: XR - 8.5, colW: [2.0, XR - 8.5 - 2.0], rowH: 0.45, fontSize: 15, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.04, 0.12, 0.04, 0.12] });
  card(s, 8.5, 4.95, XR - 8.5, 1.55, { fill: { color: BLUE, transparency: 88 }, objectName: "squeeze note" });
  txt(s, [{ text: "Going from 0 to 1 mm/h moves the value as much as going from 50 to 100 mm/h.", options: { bold: true, color: NAVY, breakLine: true } },
    { text: "Dry stays exactly 0. After the cGAN, the squeeze is undone to give mm/h again." }],
    { x: 8.75, y: 5.02, w: XR - 9.0, h: 1.42, fontSize: 14, valign: "middle" });
  s.addNotes(
    "Most of the time it does not rain, and now and then there is a very heavy storm. If we used rain as it is, the rare storms would dominate and the model would ignore light and moderate rain. " +
    "So we squeeze the big values. Look at the table: going from 0 to 1 mm/h moves the value by 0.30, almost the same as going from 50 to 100 mm/h. " +
    "Dry stays exactly zero. After the model has made its rain maps, the squeeze is undone, so the output is in mm/h again, capped at 100 mm/h. " +
    "If asked for the formula: log10(1 + x); the reverse is 10 to the power y, minus 1.");

  // ------------------------------------------------------------ section 4
  s = divider("Missing data", "04", "Dealing with missing data", "First ask why it is missing, then decide what to do");
  s.addNotes("About 25 minutes. Why data goes missing, what the system does today, how to fill gaps at gauges, and what this means for tomorrow's scores.");

  // ------------------------------------------------------------ 16 mechanisms
  s = content("Missing data", "Why data is missing changes what we may do");
  const mech = [
    ["MdBatteryAlert", "Bad luck", "A logger battery dies on an ordinary day.", "Safe to skip the day, or fill it from neighbours.", GREEN],
    ["MdEventBusy", "Predictable gaps", "A manual gauge is not read on a public holiday, so two days arrive as one total.", "Fill using what you know: neighbours, satellite. Split two-day totals with care.", GOLD],
    ["MdFlood", "Weather-driven gaps", "The gauge overflows, or the road to it floods, in the heaviest storm.", "Never just skip it: that hides the extremes. Flag it and report it.", RED],
  ];
  mech.forEach(([ic, plainName, ex, act, col], i) => {
    const x = X0 + i * (fw + 0.3);
    card(s, x, 1.55, fw, 5.1, { objectName: `cause ${plainName}` });
    badge(s, ic, i === 1 ? HEX.dk2 : W, x + 0.3, 1.8, 0.7, col, plainName);
    txt(s, plainName, { x: x + 0.3, y: 2.7, w: fw - 0.6, h: 0.5, fontSize: 21, bold: true, color: NAVY });
    txt(s, ex, { x: x + 0.3, y: 3.35, w: fw - 0.6, h: 1.3, fontSize: 16 });
    card(s, x + 0.2, 5.05, fw - 0.4, 1.4, { fill: { color: WHITE }, shadow: shadow(), objectName: `action ${plainName}` });
    txt(s, act, { x: x + 0.4, y: 5.12, w: fw - 0.8, h: 1.26, fontSize: 15, bold: true, color: NAVY, valign: "middle" });
  });
  s.addNotes(
    "Before filling a gap, ask why it is there. Some gaps are just bad luck, and are safe to skip or fill. " +
    "Some have a pattern we can predict, like holidays, and we can fill them using neighbours or the satellite. " +
    "The dangerous ones are caused by the weather itself: the gauge fails in exactly the storm we most care about. " +
    "If we simply skip those days, our records and our scores look calmer than reality. " +
    "Ask the room for examples from their own network. " +
    "(Statisticians call these three cases missing completely at random, missing at random, and missing not at random.)");

  // ------------------------------------------------------------ 17 pipeline gaps
  s = content("Missing data", "What the SEWAA system does with gaps today");
  ["If…", "the system…", "so…"].forEach((t, i) => {
    const xs3 = [X0, X0 + 3.45, X0 + 9.1];
    txt(s, t, { x: xs3[i], y: 1.4, w: 3, h: 0.3, fontSize: 13, bold: true, color: SLATE });
  });
  const lanes = [
    ["MdCloudDownload", "A forecast file is missing or broken",
      "Tries three download sites in turn and only accepts a complete file",
      "If none works, no forecast is made that day: better no forecast than a wrong one"],
    ["MdBlock", "Some values in a forecast map are empty",
      "In the CHIRPS and RFE runs: skips the day if rain, or many maps, are empty. A few empty values are filled in, and the problem is written to the log",
      "Example: on 28 January 2024 both wind maps arrived empty"],
    ["MdSatelliteAlt", "Satellite rain is blank over water",
      "Sets those blanks to 0 (no rain) for CHIRPS and RFE",
      "Gauge gaps are different: never fill the rain you check against"],
  ];
  lanes.forEach(([ic, trig, act, out], i) => {
    const y = 1.8 + i * 1.62;
    card(s, X0, y, 3.0, 1.42, { objectName: `trigger ${i + 1}` });
    badge(s, ic, W, X0 + 0.2, y + 0.42, 0.58, NAVY, `trigger ${i + 1}`);
    txt(s, trig, { x: X0 + 0.95, y: y + 0.1, w: 1.9, h: 1.22, fontSize: 15, bold: true, color: NAVY, valign: "middle" });
    arrow(s, X0 + 3.05, y + 0.71, X0 + 3.4, SLATE);
    card(s, X0 + 3.45, y, 5.2, 1.42, { fill: { color: BLUE, transparency: 88 }, objectName: `action ${i + 1}` });
    txt(s, act, { x: X0 + 3.65, y: y + 0.08, w: 4.8, h: 1.26, fontSize: 15, valign: "middle" });
    arrow(s, X0 + 8.7, y + 0.71, X0 + 9.05, SLATE);
    s.addText(out, { shape: S.ROUNDED_RECTANGLE, rectRadius: 0.12, x: X0 + 9.1, y, w: CW - 9.1, h: 1.42, fill: { color: NAVY },
      line: { type: "none" }, fontSize: 14, bold: true, color: WHITE, valign: "middle", margin: 10, objectName: `outcome ${i + 1}` });
  });
  s.addNotes(
    "The system already protects itself in three ways. If a forecast file cannot be downloaded properly from any of its three sources, it makes no forecast that day. Better no forecast than a wrong one. " +
    "If some values inside a forecast map are empty, it skips the day when the problem is serious, for example when rain itself is empty. Otherwise it fills the few empty values and writes a warning to the log. " +
    "Satellite rain from CHIRPS and RFE is blank over lakes and sea; those blanks are set to zero, meaning no rain. Gauge gaps are a different matter, as the next slide shows. " +
    "If asked for the detail: run_forecast.py tries the Oxford, megacorr and ICPAC data portal mirrors. The empty-value check is sanitise_fcst_input() in data.py: a map more than 90% empty counts as dead, and the day is skipped if rain, the climatology, or more than a third of the maps are dead. " +
    "That check currently runs in the CHIRPS and RFE scoring path (forecast_date_MW.py), not yet in the IMERG forecast script, which is a possible improvement for Thursday's discussion. " +
    "Detail: dataset_config.py sets truth_nan_to_zero for CHIRPS and RFE; IMERG blanks are left as they are.");

  // ------------------------------------------------------------ 18 station gaps
  s = content("Missing data", "Filling gaps at gauges: match the method to the weather");
  const th = (t, col) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: col } } });
  const tr = (a, b, c) => [{ text: a, options: { bold: true, color: NAVY } }, b, c];
  s.addTable([
    [th("Situation", NAVY), th("Do", GREEN), th("Avoid", RED)],
    tr("Temperature: one or two days missing", "Draw a straight line between the days before and after", "Doing the same for long gaps"),
    tr("Rain: one day missing", "Estimate from nearby gauges; mark it as estimated", "Guessing from the days before and after: rain starts and stops suddenly"),
    tr("Rain: no gauges nearby", "Use the satellite value (IMERG or CHIRPS), corrected; mark it", "Using the long-term average: it removes the extremes"),
    tr("A station missing more than about 20% of a season", "Leave it out of that season's scores", "Mixing filled and real values without saying so"),
    tr("Rain data used to check the cGAN", "Never fill it: compare only where rain was really measured", "Filling any of it"),
  ], { x: X0, y: 1.55, w: CW, colW: [3.4, 4.6, 4.133], rowH: [0.5, 0.82, 0.82, 0.82, 0.82, 0.82], fontSize: 15, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.05, 0.12, 0.05, 0.12] });
  txt(s, "20% is a common rule of thumb, not a standard: agree on a number for this validation and write it down.",
    { x: X0, y: 6.3, w: CW, h: 0.4, fontSize: 13, italic: true, color: SLATE });
  s.addNotes(
    "Temperature changes smoothly, so for a day or two we can draw a straight line between the days around the gap. " +
    "Rain does not change smoothly: it starts and stops suddenly. So for rain we borrow from nearby gauges or the satellite, not from the days before and after. " +
    "Always mark a filled value as estimated. " +
    "The most important row is the last one: the rain we use to check the cGAN must never be filled. Otherwise we are partly checking our own guesses.");

  // ------------------------------------------------------------ 19 common mask
  s = content("Missing data", "Missing data changes the scores you compute");
  s.addShape(S.OVAL, { x: 0.9, y: 1.85, w: 3.9, h: 3.9, fill: { color: BLUE, transparency: 72 }, line: { color: BLUE, width: 1.5 }, objectName: "forecast set" });
  s.addShape(S.OVAL, { x: 3.4, y: 1.85, w: 3.9, h: 3.9, fill: { color: GREEN, transparency: 72 }, line: { color: GREEN, width: 1.5 }, objectName: "observation set" });
  txt(s, [{ text: "Forecast", options: { bold: true, breakLine: true } }, { text: "only: not used" }], { x: 1.2, y: 3.45, w: 1.9, h: 0.7, fontSize: 14, color: NAVY });
  txt(s, [{ text: "Observation", options: { bold: true, breakLine: true } }, { text: "only: not used" }], { x: 5.3, y: 3.45, w: 1.9, h: 0.7, fontSize: 14, color: NAVY, align: "right" });
  txt(s, [{ text: "Matching", options: { breakLine: true } }, { text: "pairs" }], { x: 3.45, y: 3.35, w: 1.3, h: 0.9, fontSize: 18, bold: true, color: NAVY, align: "center", valign: "middle" });
  txt(s, "Both exist and passed the checks", { x: 2.4, y: 5.9, w: 3.4, h: 0.35, fontSize: 13, italic: true, color: SLATE, align: "center" });
  const mrules = [
    ["MdCompareArrows", "Compare matching pairs only", "A station-day counts only if both the forecast and the observation exist and passed the checks"],
    ["MdDescription", "Always say how much data you used", "How many stations, and how many days"],
    ["MdInsights", "Check each rainy season", "March–May and September–December can have very different gaps"],
  ];
  mrules.forEach(([ic, h, t], i) => {
    const y = 1.55 + i * 1.25;
    badge(s, ic, W, 7.95, y + 0.05, 0.58, BLUE, h);
    txt(s, [{ text: h, options: { bold: true, fontSize: 17, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 15 } }],
      { x: 8.75, y, w: XR - 8.75, h: 1.15 });
  });
  card(s, 7.95, 5.4, XR - 7.95, 1.25, { fill: { color: GOLD, transparency: 70 }, objectName: "day 3 bridge" });
  txt(s, "Tomorrow (Day 3): every forecast score, such as Bias, MAE, RMSE and CRPS, uses these matching pairs.",
    { x: 8.2, y: 5.4, w: XR - 8.45, h: 1.25, fontSize: 15, bold: true, color: NAVY, valign: "middle" });
  s.addNotes(
    "Tomorrow we will score the forecasts. A score is only fair if forecast and observation are compared on exactly the same stations and days. " +
    "So we only use matching pairs: where both exist and both passed the checks. " +
    "Always say how many stations and days a score is based on. " +
    "And check each rainy season separately, because the gaps may be worse in the wettest months.");

  // ------------------------------------------------------------ section 5
  s = divider("Practice and wrap-up", "05", "Hands-on", "Four short exercises on real files");
  s.addNotes("About 35 minutes including questions. Work in pairs, ideally with one person in each pair who is used to Python.");

  // ------------------------------------------------------------ 20 exercises
  s = content("Practice and wrap-up", "Four exercises, one for each idea");
  const ex = [
    ["Check a forecast file", "Does it open? Are all forecast hours there? Are any values empty?", "one IFS forecast file"],
    ["Rescale and look", "Put the values on one scale, then check that nothing is wildly large", "the model's scaling file"],
    ["Check a Rwanda rain gauge", "Find missing codes, impossible values, stuck values and disagreements with neighbours", "Meteo Rwanda daily station data"],
    ["Match a gauge to the model", "Find the gauge's grid box and its 8 am–8 am rain, then compare with the satellite and the cGAN", "a cGAN output file"],
  ];
  const ew = (CW - 0.3) / 2, eh2 = 2.4;
  ex.forEach(([h, b, u], i) => {
    const x = X0 + (i % 2) * (ew + 0.3), y = 1.5 + Math.floor(i / 2) * (eh2 + 0.3);
    card(s, x, y, ew, eh2, { objectName: `exercise ${i + 1}` });
    numDot(s, i + 1, x + 0.3, y + 0.3, 0.7, GOLD, NAVY, 22);
    txt(s, h, { x: x + 1.25, y: y + 0.3, w: ew - 1.5, h: 0.5, fontSize: 19, bold: true, color: NAVY });
    txt(s, b, { x: x + 1.25, y: y + 0.85, w: ew - 1.5, h: 0.85, fontSize: 16 });
    txt(s, [{ text: "Uses: ", options: { bold: true } }, { text: u }], { x: x + 1.25, y: y + 1.8, w: ew - 1.5, h: 0.4, fontSize: 14, color: SLATE });
  });
  s.addNotes(
    "Four short exercises, one for each part of today. " +
    "Exercises 1 and 2 can use the starter script in the backup slides at the end. " +
    "Exercise 3 needs a daily rainfall record from one or two Meteo Rwanda stations. " +
    "Exercise 4 prepares this afternoon's practical and tomorrow's scoring. " +
    "File names if needed: IFS_<date>_00Z.nc, FCSTNorm2018.pkl, and the cGAN output GAN_<date>_00Z_v<lead>.nc.");

  // ------------------------------------------------------------ 21 takeaways
  s = content("Practice and wrap-up", "Five things to remember");
  const take = [
    ["Check data before using it", "Complete? Possible? Consistent? Believable? Agrees with neighbours?"],
    ["Line everything up", "Same grid, same units (mm/h), same day (8 am to 8 am)"],
    ["Rescale with the model's own numbers", "Always use the numbers the model was trained with"],
    ["Ask why data is missing before filling it", "And never fill the rain you use to check the model"],
    ["Flag, don't delete", "Keep the original value and a note of every change"],
  ];
  take.forEach(([h, t], i) => {
    const y = 1.5 + i * 1.03;
    numDot(s, i + 1, X0, y + 0.1, 0.62, NAVY, WHITE, 20);
    txt(s, [{ text: h, options: { bold: true, fontSize: 19, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 15, color: SLATE } }],
      { x: X0 + 0.9, y, w: 6.9, h: 0.95 });
  });
  card(s, 8.6, 1.5, XR - 8.6, 5.15, { fill: { color: NAVY }, objectName: "checklist" });
  txt(s, "Before any data reaches the cGAN", { x: 8.9, y: 1.75, w: XR - 9.2, h: 0.75, fontSize: 17, bold: true, color: GOLD });
  ["File complete, all forecast hours there", "No empty or impossible values", "Rain in mm per hour", "Values on one scale", "Say how much data was used"].forEach((t, i) => {
    const y = 2.65 + i * 0.78;
    s.addImage({ data: ICON[`MdCheckCircle-${HEX.accent6}`], x: 8.9, y: y + 0.04, w: 0.4, h: 0.4, altText: "check" });
    txt(s, t, { x: 9.45, y, w: XR - 9.65, h: 0.5, fontSize: 15, color: WHITE, valign: "middle" });
  });
  s.addNotes("These five points are the whole session in one slide. Then questions, then the exercises.");

  // ------------------------------------------------------------ 22 closing
  s = pres.addSlide({ masterName: "TITLE", sectionTitle: "Practice and wrap-up" });
  s.addText("Questions and discussion", { placeholder: "kicker" });
  s.addText("Thank you  ·  Murakoze", { placeholder: "title" });
  s.addText("Next, at 14:00: practical session on running and testing the cGAN model", { placeholder: "subtitle" });
  s.addText([
    { text: "Joel Nyongesa", options: { fontSize: 22, bold: true, breakLine: true } },
    { text: "Data Scientist  ·  ICPAC", options: { fontSize: 14, color: MIST, breakLine: true } },
    { text: "Code: github.com/icpac-igad/SEWAA-forecasts", options: { fontSize: 14, color: MIST } },
  ], { placeholder: "presenter" });
  s.addNotes("Thank the participants. Ask Meteo Rwanda to share any checks or thresholds they already use; they belong in the workshop report and the plan for running the cGAN operationally.");

  // ================================================================ backup
  s = divider("Backup", "+", "Backup slides", "More detail, if questions come up");
  s.addNotes("Only show these if someone asks for more technical detail.");

  // ------------------------------------------------------------ B1 balancing
  s = content("Backup", "Backup: how the training examples are chosen");
  s.addChart(pres.charts.BAR, [{ name: "Share of training pieces", labels: ["< 0.2", "0.2–0.3", "0.3–0.45", "≥ 0.45"], values: [40, 30, 20, 10] }], {
    x: X0, y: 1.5, w: 6.5, h: 5.0, barDir: "col", chartColors: [HEX.accent1, HEX.accent1, HEX.accent1, HEX.accent1],
    showTitle: true, title: "Share of training pieces taken from each rain class", titleFontSize: 14, titleColor: HEX.dk2, titleFontFace: "+mn-lt",
    showValue: true, dataLabelPosition: "outEnd", dataLabelFormatCode: '0"%"', dataLabelFontSize: 14, dataLabelColor: HEX.dk2, dataLabelFontFace: "+mn-lt",
    catAxisLabelColor: HEX.accent5, valAxisLabelColor: HEX.accent5, catAxisLabelFontSize: 13, valAxisLabelFontSize: 12,
    catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt", valAxisMaxVal: 50, valAxisMinVal: 0, valAxisMajorUnit: 10, valAxisLabelFormatCode: '0"%"',
    showCatAxisTitle: true, catAxisTitle: "Average rain over the piece (mm/h)", catAxisTitleFontSize: 13, catAxisTitleColor: HEX.accent5, catAxisTitleFontFace: "+mn-lt",
    valGridLine: { color: "E3E9EE", size: 0.75 }, catGridLine: { style: "none" }, showLegend: false, barGapWidthPct: 60,
  });
  [["Cut many pieces, 128 × 128 grid boxes each, from every training day (2018–2021)"],
   ["Each piece pairs the IFS inputs with the observed rain for the same place and day"],
   ["Sort the pieces from dry to wet"],
   ["Pick wet pieces more often than they happen in nature, so the model learns about rain"]].forEach(([t], i) => {
    const y = 1.6 + i * 0.95;
    numDot(s, i + 1, 7.5, y, 0.5, NAVY, WHITE, 14);
    txt(s, t, { x: 8.2, y: y - 0.02, w: XR - 8.2, h: 0.85, fontSize: 15 });
  });
  card(s, 7.5, 5.55, XR - 7.5, 1.0, { fill: { color: GOLD, transparency: 70 }, objectName: "validation note" });
  txt(s, "When we check the model in Rwanda, we use every day, not this wetter selection.",
    { x: 7.75, y: 5.55, w: XR - 8.0, h: 1.0, fontSize: 16, bold: true, color: NAVY, valign: "middle" });
  s.addNotes(
    "Most days and most places are dry, so if training examples were chosen at random the model would mostly learn 'no rain'. " +
    "So wetter pieces are picked more often: 40, 30, 20 and 10 percent from the four classes, from driest to wettest. " +
    "Because training sees more rain than nature does, the checking must use every day as it really happened. " +
    "Source: tfrecords_generator.py and config.yaml (training_weights).");

  // ------------------------------------------------------------ B2 golden rules
  s = content("Backup", "Backup: rules for the scaling numbers");
  const gold = [
    ["MdLock", "Take them from training data only", "They come from the 2018 forecasts; never recompute them on the period being checked"],
    ["MdInventory2", "Keep them with the model", "The forecast must use exactly the numbers the model was trained with"],
    ["MdStorage", "Protect the file", "Opening it the wrong way on Windows can corrupt it"],
    ["MdSpeed", "Check the result", "After rescaling, no value should be huge or empty"],
    ["MdAutoFixHigh", "New data, new numbers", "The IMERG and CHIRPS models each have their own scaling file"],
  ];
  gold.forEach(([ic, h, t], i) => {
    const y = 1.5 + i * 1.02;
    badge(s, ic, W, X0, y + 0.08, 0.58, i === 0 ? RED : NAVY, h);
    txt(s, [{ text: h, options: { bold: true, fontSize: 17, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 15 } }],
      { x: X0 + 0.85, y, w: 6.45, h: 0.95 });
  });
  txt(s, "The scaling file (IMERG daily model)", { x: 8.0, y: 1.5, w: XR - 8.0, h: 0.4, fontSize: 16, bold: true, color: NAVY });
  const kh = (t) => ({ text: t, options: { bold: true, color: WHITE, fill: { color: NAVY }, align: "right" } });
  const kr = (f, a, b, c, d) => [{ text: f, options: { bold: true, color: NAVY } }, ...[a, b, c, d].map((v) => ({ text: v, options: { align: "right" } }))];
  s.addTable([
    [{ text: "Field", options: { bold: true, color: WHITE, fill: { color: NAVY } } }, kh("min"), kh("max"), kh("average"), kh("spread")],
    kr("Rain", "0", "23.43", "0.096", "0.199"),
    kr("Temp.", "270.9", "322.0", "298.4", "5.64"),
    kr("Pressure", "65,720", "103,549", "94,920", "5,503"),
    kr("Vapour", "0.47", "76.85", "30.81", "13.03"),
    kr("Wind", "−34.59", "32.61", "−1.31", "4.93"),
  ], { x: 8.0, y: 2.0, w: XR - 8.0, colW: [0.95, 0.85, 0.95, 0.95, XR - 8.0 - 3.7], rowH: 0.5, fontSize: 13, color: INK, valign: "middle",
    border: { type: "solid", pt: 0.75, color: "D5DEE6" }, margin: [0.04, 0.06, 0.04, 0.06] });
  txt(s, "Units as stored: rain in mm/h, temperature in K, pressure in Pa, vapour in kg m⁻², east–west wind at 700 hPa in m/s.",
    { x: 8.0, y: 5.15, w: XR - 8.0, h: 0.6, fontSize: 12, italic: true, color: SLATE });
  s.addNotes(
    "The scaling numbers are part of the model. They were calculated once, from the 2018 forecasts, and must never be recalculated on new data. " +
    "The file is FCSTNorm2018.pkl. The project notes that opening it with Windows line endings corrupts it, which stops the forecast from running. " +
    "Each dataset (IMERG, CHIRPS, RFE) has its own file under datasets/<name>/24h.");

  // ------------------------------------------------------------ B3 code
  s = content("Backup", "Backup: a starter check script for one forecast file");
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
    ["Is it complete?", "Does the file open, with every forecast hour?"],
    ["Empty or impossible?", "How much is empty, and the smallest and largest values"],
    ["Does it agree with itself?", "Showery rain must never be more than total rain"],
    ["Rescaled correctly?", "Temperature should land roughly between −5 and +5"],
  ];
  notesCode.forEach(([h, t], i) => {
    const y = 1.55 + i * 1.28;
    numDot(s, i + 1, 9.5, y, 0.5, GOLD, NAVY, 14);
    txt(s, [{ text: h, options: { bold: true, fontSize: 16, color: NAVY, breakLine: true } }, { text: t, options: { fontSize: 14 } }],
      { x: 10.15, y: y - 0.03, w: XR - 10.15, h: 1.15 });
  });
  s.addNotes(
    "For colleagues who use Python. The four blocks of code answer the four questions on the right. " +
    "NaN means an empty value. tp is total rain, cp is showery (convective) rain, t2m is 2 m temperature, sp is surface pressure, u700 and v700 are winds at 700 hPa. " +
    "The scaling file FCSTNorm2018.pkl is in datasets/imerg/24h/ in the repository. Tested on a file with the same structure as the real forecast files.");

  await pres.writeFile({ fileName: OUT });
  await applyTheme(OUT, THEME);
  console.log("wrote", OUT);
}

build().catch((e) => { console.error(e); process.exit(1); });
