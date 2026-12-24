// A small picture of what Seurat does: mixed cells become a labelled map.
// Simulated cells, drawn on a canvas, no libraries.
(() => {
  const box = document.getElementById("seurat-map");
  // name, marker gene, centre x/y, radius x/y, cells, colour (和色)
  const types = [
    ["T cells", "CD3D", .3, .33, .13, .17, 300, "#165E83"],
    ["NK cells", "GNLY", .52, .2, .07, .09, 110, "#7A5C9E"],
    ["B cells", "MS4A1", .77, .3, .09, .13, 170, "#B94047"],
    ["Monocytes", "LYZ", .62, .7, .14, .13, 240, "#3E7B4F"],
    ["Platelets", "PPBP", .2, .8, .05, .06, 50, "#D9920A"],
  ];
  const steps = [
    ["Mix", "A sample arrives with all its cells jumbled together."],
    ["Measure", "The lab counts the active genes in each cell. Here is one gene, MS4A1: orange cells use it a lot."],
    ["Map", "Seurat places cells with similar gene activity near each other. Islands appear."],
    ["Group", "It finds the groups and gives each one a number."],
    ["Name", "Marker genes reveal who lives on each island. Pick a gene to see where it lights up."],
  ];
  const ON = "#EB6101", OFF = "#C9C3B4", INK = "#595857", PAPER = "#FBFAF5";

  let seed = 77; // fixed, so the picture is the same every time
  const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647;
  const inDisc = () => { const a = rnd() * 6.283, r = Math.sqrt(rnd()); return [Math.cos(a) * r, Math.sin(a) * r]; };

  const cells = [];
  types.forEach((t, kind) => {
    for (let i = 0; i < t[6]; i++) {
      const [u, v] = inDisc(), [p, q] = inDisc();
      cells.push({
        kind, order: rnd(),
        mixed: [.5 + p * .33, .5 + q * .44],
        map: [t[2] + u * t[4], t[3] + v * t[5]],
        genes: types.map((_, g) => rnd() < (g === kind ? .93 : .04)),
      });
    }
  });
  cells.sort((a, b) => a.order - b.order);
  cells.forEach((c, i) => {
    c.grid = [.04 + (i % 40) / 39 * .92, .05 + Math.floor(i / 40) / 21 * .9];
    c.at = c.mixed;
  });

  const row = (label) => {
    const d = document.createElement("div");
    d.className = "map-row"; d.setAttribute("role", "group"); d.setAttribute("aria-label", label);
    return box.appendChild(d);
  };
  const button = (parent, text, click) => {
    const b = document.createElement("button");
    b.type = "button"; b.textContent = text; b.onclick = click;
    return parent.appendChild(b);
  };

  let step = 0, gene = -1, timer = 0;
  const stepRow = row("Step");
  const stepButtons = steps.map((s, i) => button(stepRow, `${i + 1}. ${s[0]}`, () => { step = i; gene = -1; go(); }));
  const say = box.appendChild(document.createElement("p"));
  say.setAttribute("aria-live", "polite");
  const canvas = box.appendChild(document.createElement("canvas"));
  canvas.setAttribute("role", "img");
  canvas.setAttribute("aria-label", "Dots for simulated blood cells, which gather into five labelled cell types");
  const geneRow = row("Colour by gene");
  const geneButtons = ["Cell type", ...types.map((t) => t[1])].map((name, i) =>
    button(geneRow, name, () => { step = 4; gene = i - 1; go(); }));

  const goal = (c) => step === 0 ? c.mixed : step === 1 ? c.grid : c.map;

  function draw() {
    const w = canvas.clientWidth, h = canvas.clientHeight, d = devicePixelRatio || 1;
    canvas.width = w * d; canvas.height = h * d;
    const x = canvas.getContext("2d");
    x.scale(d, d);
    const shown = step === 1 ? 2 : gene, size = Math.max(2.4, Math.min(4.5, w / 190));
    for (const c of cells) {
      x.fillStyle = shown >= 0 ? (c.genes[shown] ? ON : OFF) : step > 2 ? types[c.kind][7] : OFF;
      x.beginPath(); x.arc(c.at[0] * w, c.at[1] * h, size, 0, 7); x.fill();
    }
    if (step < 3 || timer) return;
    x.font = `bold ${w < 500 ? 14 : 16}px Helvetica, sans-serif`;
    x.textAlign = "center"; x.lineJoin = "round"; x.lineWidth = 5; x.strokeStyle = PAPER; x.fillStyle = INK;
    types.forEach((t, i) => {
      const label = step === 3 ? String(i) : t[0], y = (t[3] + t[5]) * h + 20;
      x.strokeText(label, t[2] * w, y); x.fillText(label, t[2] * w, y);
    });
  }

  function go() {
    cancelAnimationFrame(timer); timer = 0;
    stepButtons.forEach((b, i) => b.setAttribute("aria-pressed", i === step));
    geneButtons.forEach((b, i) => b.setAttribute("aria-pressed", step > 2 && i === gene + 1));
    say.textContent = gene >= 0 ? `${types[gene][1]} is mostly active in ${types[gene][0]}: it is their marker gene.` : steps[step][1];
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
      cells.forEach((c) => { c.at = goal(c); });
      return draw();
    }
    const from = cells.map((c) => c.at), start = performance.now();
    const frame = (now) => {
      const u = Math.min(1, Math.max(0, (now - start) / 900)), k = u * u * (3 - 2 * u);
      cells.forEach((c, i) => { const g = goal(c), f = from[i]; c.at = [f[0] + (g[0] - f[0]) * k, f[1] + (g[1] - f[1]) * k]; });
      timer = u < 1 ? requestAnimationFrame(frame) : 0;
      draw();
    };
    timer = requestAnimationFrame(frame);
  }

  go();
  new ResizeObserver(draw).observe(canvas);
})();
