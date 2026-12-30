// The highlighter at the top of the page: a small, simplified version of the checks Kistulentz
// runs as you type. Long sentences, adverbs, passive voice, wordy phrases and AI-sounding
// phrasing are marked live, and the reading grade (Flesch-Kincaid) updates with every edit.
(() => {
  const SAMPLE = "The opening chapter was rewritten by the author three times. In today’s crowded market, a first line isn’t just a hook, it’s a promise. Writers who really want to hold a reader should utilize short sentences in order to keep the pace moving, because a reader who is forced to wade through long and winding clauses that never seem to end will quietly close the book and pick up something else instead. Short sentences land.";
  const TARGET = 6;
  const PHRASES = ["in order to", "utilize", "utilise", "due to the fact that", "at this point in time", "a number of", "prior to",
    "in the event that", "with regard to", "commence", "facilitate", "in spite of the fact that", "for the purpose of", "is able to"];
  const AI = ["in today’s", "in today's", "isn’t just", "isn't just", "it’s not just", "it's not just", "not only", "delve", "tapestry",
    "testament to", "it’s worth noting", "it's worth noting", "plays a crucial role", "navigate the", "embark on", "unlock", "game-changer", "ever-evolving"];
  const NOT_ADVERBS = new Set(["only", "family", "early", "likely", "reply", "apply", "supply", "fly", "july", "holy", "ugly", "lonely", "friendly",
    "lovely", "silly", "belly", "rely", "italy", "bully", "jelly", "ally", "daily", "elderly", "curly", "costly", "lively", "orderly", "chilly",
    "hilly", "rally", "tally", "emily", "lily", "molly", "sally", "kelly", "assembly", "anomaly", "butterfly", "monopoly", "melancholy"]);
  const BE = "(?:am|is|are|was|were|be|been|being)";
  const IRREGULAR = "made|done|built|taken|given|seen|known|told|found|held|kept|left|lost|paid|put|said|sent|set|shown|sold|thought|won|written|rewritten|broken|chosen|driven|eaten|fallen|forgotten|hidden|spoken|stolen|worn|bought|brought|caught|taught|felt|heard|read|led|met";
  const PASSIVE = new RegExp(`\\b${BE}\\s+(?:\\w+ly\\s+)?(?:\\w+ed|${IRREGULAR})\\b`, "gi");

  const $ = (id) => document.getElementById(id);
  const draft = $("draft"), backdrop = $("backdrop"), hint = $("hint"), won = $("won");
  let edited = false, shownWin = false;

  const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

  function syllables(word) {
    word = word.toLowerCase().replace(/[^a-z]/g, "");
    if (word.length <= 3) return word ? 1 : 0;
    word = word.replace(/(?:[^laeiouy]es|ed|[^laeiouy]e)$/, "").replace(/^y/, "");
    const groups = word.match(/[aeiouy]{1,2}/g);
    return groups ? groups.length : 1;
  }

  function sentencesOf(text) {
    const out = [], re = /[^.!?\n]+(?:[.!?]+["”’)]*|$)/g;
    let m;
    while ((m = re.exec(text))) {
      if (!m[0].trim()) { if (re.lastIndex === m.index) re.lastIndex++; continue; }
      const lead = m[0].match(/^\s*/)[0].length;
      out.push({ start: m.index + lead, end: m.index + m[0].length, text: m[0].trim() });
    }
    return out;
  }

  function wordMarks(text) {
    const marks = [], lower = text.toLowerCase();
    const add = (start, end, kind) => { if (!marks.some((k) => start < k.end && end > k.start)) marks.push({ start, end, kind }); };
    for (const list of [[AI, "ai"], [PHRASES, "phrase"]]) {
      for (const p of list[0]) {
        let i = lower.indexOf(p);
        while (i !== -1) {
          const before = i === 0 || /\W/.test(lower[i - 1]), after = i + p.length >= lower.length || /\W/.test(lower[i + p.length]);
          if (before && after) add(i, i + p.length, list[1]);
          i = lower.indexOf(p, i + p.length);
        }
      }
    }
    let m;
    PASSIVE.lastIndex = 0;
    while ((m = PASSIVE.exec(text))) add(m.index, m.index + m[0].length, "passive");
    const adverb = /\b[a-z]+ly\b/gi;
    while ((m = adverb.exec(text))) if (!NOT_ADVERBS.has(m[0].toLowerCase()) && m[0].length > 4) add(m.index, m.index + m[0].length, "adverb");
    return marks.sort((a, b) => a.start - b.start);
  }

  function analyse() {
    const text = draft.value, sents = sentencesOf(text), marks = wordMarks(text);
    const counts = { hard: 0, vhard: 0, adverb: 0, passive: 0, phrase: 0, ai: 0 };
    let words = 0, syll = 0;
    for (const s of sents) {
      const w = s.text.match(/[A-Za-z’']+/g) || [];
      s.words = w.length;
      words += w.length;
      syll += w.reduce((n, x) => n + syllables(x), 0);
      s.kind = s.words >= 30 ? "vhard" : s.words >= 20 ? "hard" : "";
      if (s.kind) counts[s.kind]++;
    }
    for (const k of marks) counts[k.kind]++;
    const n = sents.filter((s) => s.words).length;
    const grade = words && n ? Math.max(0, 0.39 * (words / n) + 11.8 * (syll / words) - 15.59) : 0;

    // the highlighted copy behind the text box: sentence marks wrap word marks
    let html = "", at = 0;
    const word = (from, to) => {
      let out = "", i = from;
      for (const k of marks) {
        if (k.end <= from || k.start >= to) continue;
        const a = Math.max(k.start, from), b = Math.min(k.end, to);
        out += esc(text.slice(i, a)) + `<mark class="w-${k.kind}">${esc(text.slice(a, b))}</mark>`;
        i = b;
      }
      return out + esc(text.slice(i, to));
    };
    for (const s of sents) {
      html += word(at, s.start);
      html += s.kind ? `<mark class="s-${s.kind}">${word(s.start, s.end)}</mark>` : word(s.start, s.end);
      at = s.end;
    }
    html += word(at, text.length);
    backdrop.innerHTML = html + "\n";
    backdrop.scrollTop = draft.scrollTop;

    const g = Math.round(grade * 10) / 10;
    $("grade").textContent = g.toFixed(1);
    $("grade").classList.toggle("good", g <= TARGET && words > 0);
    $("words").textContent = words;
    $("sentences").textContent = n;
    for (const k in counts) $("n-" + k).textContent = counts[k];

    if (!edited) return;
    const marked = Object.values(counts).reduce((a, b) => a + b, 0);
    if (words >= 25 && g <= TARGET && !counts.vhard && !counts.hard) {
      if (!shownWin) {
        shownWin = true;
        $("won-grade").textContent = g.toFixed(1);
        hint.textContent = `Grade ${g.toFixed(1)}, with no sentence too long.`;
        setTimeout(() => { won.hidden = false; $("won-title").focus(); }, 400);
      }
    } else if (counts.vhard) {
      hint.textContent = "Split the red sentence in two. Kistulentz flags sentences of 30 words or more.";
    } else if (counts.hard) {
      hint.textContent = "Better. The yellow sentence still runs 20 words or more.";
    } else if (g > TARGET) {
      hint.textContent = `Grade ${g.toFixed(1)}. Shorter words bring it down toward ${TARGET}.`;
    } else {
      hint.textContent = marked ? `${marked} highlight${marked === 1 ? "" : "s"} left. Each one is advice, not a rule.` : "Clean.";
    }
  }

  let timer;
  draft.addEventListener("input", () => { edited = true; clearTimeout(timer); timer = setTimeout(analyse, 120); });
  draft.addEventListener("scroll", () => { backdrop.scrollTop = draft.scrollTop; });
  function reset() {
    draft.value = SAMPLE;
    edited = false;
    shownWin = false;
    won.hidden = true;
    hint.textContent = "Try it: rewrite the red sentence and watch the grade fall.";
    analyse();
  }
  $("reset").addEventListener("click", reset);
  $("again").addEventListener("click", () => { won.hidden = true; draft.focus(); });
  reset();

  // the bottom bar on phones, once the hero's button has scrolled away
  const stick = $("stick"), heroBuy = document.querySelector(".pitch .buy"), end = document.querySelector(".last");
  if ("IntersectionObserver" in window && heroBuy) {
    let pastHero = false, atEnd = false;
    const show = () => stick.classList.toggle("on", pastHero && !atEnd);
    new IntersectionObserver(([e]) => { pastHero = !e.isIntersecting && e.boundingClientRect.top < 0; show(); }).observe(heroBuy);
    new IntersectionObserver(([e]) => { atEnd = e.isIntersecting; show(); }).observe(end);
  }
})();
