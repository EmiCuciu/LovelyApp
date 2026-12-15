const MONTHS = [
  { key: '2026-12', label: 'December 2026', days: 31, startOffset: 1, today: 15 },
  { key: '2027-01', label: 'January 2027', days: 31, startOffset: 4, today: null }
];

const builtInMemories = {
  '2026-12': {
    2: {
      date: 'Tuesday, 2 December',
      title: 'Morning coffee',
      mood: 'Soft',
      location: 'Home',
      note: 'We made coffee and talked before work. Nothing big, but it felt like the kind of morning I want to remember.',
      author: 'Written by Mia',
      cover: 'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=1200&q=80&auto=format&fit=crop',
      photos: [
        'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=600&q=80&auto=format&fit=crop',
        'https://images.unsplash.com/photo-1511920170033-f8396924c348?w=600&q=80&auto=format&fit=crop',
        'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=600&q=80&auto=format&fit=crop'
      ]
    },
    12: {
      date: 'Saturday, 12 December',
      title: 'A slow day together',
      mood: 'Calm',
      location: 'Bucharest',
      note: 'We stayed in, cooked pasta, and watched old photos. I loved how easy today felt. No plans, no rush — just us, and the feeling that this is exactly where I want to be.',
      author: 'Written by Alex',
      cover: 'https://images.unsplash.com/photo-1522673607200-164d1b6ce486?w=1200&q=80&auto=format&fit=crop',
      photos: [
        'https://images.unsplash.com/photo-1522673607200-164d1b6ce486?w=600&q=80&auto=format&fit=crop',
        'https://images.unsplash.com/photo-1474552226712-ac0f0961a954?w=600&q=80&auto=format&fit=crop',
        'https://images.unsplash.com/photo-1516589178581-6cd7833ae3b2?w=600&q=80&auto=format&fit=crop'
      ]
    },
    19: {
      date: 'Friday, 19 December',
      title: 'City lights',
      mood: 'Happy',
      location: 'Old Town',
      note: 'We walked nowhere in particular and ended up laughing at everything. The city felt warm even in winter.',
      author: 'Written by Mia',
      cover: 'https://images.unsplash.com/photo-1519671482749-fd09be7ccebf?w=1200&q=80&auto=format&fit=crop',
      photos: [
        'https://images.unsplash.com/photo-1519671482749-fd09be7ccebf?w=600&q=80&auto=format&fit=crop',
        'https://images.unsplash.com/photo-1470229722913-7c0e2dbbafd3?w=600&q=80&auto=format&fit=crop',
        'https://images.unsplash.com/photo-1533174072545-7a4b6ad7a6c3?w=600&q=80&auto=format&fit=crop'
      ]
    },
    22: {
      date: 'Monday, 22 December',
      title: 'Little surprise',
      mood: 'Grateful',
      location: 'Home',
      note: 'Alex left a note on the desk before leaving. Small thing, big smile. Keeping this one safe.',
      author: 'Written by Mia',
      cover: 'https://images.unsplash.com/photo-1518199266791-5375a83190b7?w=1200&q=80&auto=format&fit=crop',
      photos: [
        'https://images.unsplash.com/photo-1518199266791-5375a83190b7?w=600&q=80&auto=format&fit=crop',
        'https://images.unsplash.com/photo-1455659817273-f96807779a8a?w=600&q=80&auto=format&fit=crop',
        'https://images.unsplash.com/photo-1474552226712-ac0f0961a954?w=600&q=80&auto=format&fit=crop'
      ]
    }
  },
  '2027-01': {
    1: {
      date: 'Friday, 1 January',
      title: 'New year, same us',
      mood: 'Hopeful',
      location: 'Home',
      note: 'First day of the year. Quiet, warm, and together. Good start.',
      author: 'Written by Alex',
      cover: 'https://images.unsplash.com/photo-1467810563316-b5476525c0f9?w=1200&q=80&auto=format&fit=crop',
      photos: [
        'https://images.unsplash.com/photo-1467810563316-b5476525c0f9?w=600&q=80&auto=format&fit=crop',
        'https://images.unsplash.com/photo-1513151233558-d860c5398176?w=600&q=80&auto=format&fit=crop'
      ]
    }
  }
};

const builtInMilestones = {
  '2026-12': { 8: 'date night', 30: 'anniversary' },
  '2027-01': { 14: 'Vienna weekend' }
};
const builtInCapsules = {
  '2026-12': { 24: { revealDate: '2026-12-24', title: 'A note is waiting for 24 Dec 2026' } },
  '2027-01': {}
};

const STORAGE_KEY = 'lovely_proto_v2';
const OLD_KEY = 'lovely_proto_notes_v1';

let state = {
  monthIndex: 0,
  selectedDay: 12,
  capsuleOpened: {},
  perspectivesRevealed: {},
  modalType: 'note'
};

const grid = document.getElementById('calendar-grid');
const memoryList = document.getElementById('memory-list');

function month() { return MONTHS[state.monthIndex]; }
function monthKey() { return month().key; }
function keyFor(day) { return monthKey() + '-' + String(day); }

function loadStore() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) return JSON.parse(raw);
  } catch {}
  // migrate old notes
  try {
    const old = JSON.parse(localStorage.getItem(OLD_KEY) || '{}');
    const migrated = { notes: {}, capsules: {}, milestones: {} };
    Object.keys(old).forEach(day => {
      const v = old[day];
      if (typeof v === 'string') migrated.notes['2026-12-' + day] = { note: v, photo: '' };
      else if (v && typeof v === 'object') migrated.notes['2026-12-' + day] = { note: v.note || '', photo: v.photo || '' };
    });
    if (Object.keys(migrated.notes).length) saveStore(migrated);
    return migrated;
  } catch { return { notes: {}, capsules: {}, milestones: {} }; }
}
function saveStore(store) { localStorage.setItem(STORAGE_KEY, JSON.stringify(store)); }
function getStore() {
  const s = loadStore();
  s.notes = s.notes || {}; s.capsules = s.capsules || {}; s.milestones = s.milestones || {};
  return s;
}
function getSavedNote(day) {
  const v = getStore().notes[keyFor(day)];
  if (!v) return { note: '', photo: '' };
  if (typeof v === 'string') return { note: v, photo: '' };
  return { note: v.note || '', photo: v.photo || '' };
}
function getSavedCapsule(day) { return getStore().capsules[keyFor(day)] || null; }
function getSavedMilestone(day) { return getStore().milestones[keyFor(day)] || null; }

function getBuiltInMemory(day) { return (builtInMemories[monthKey()] || {})[day] || null; }
function getMilestone(day) {
  const saved = getSavedMilestone(day);
  if (saved) return saved.title;
  return (builtInMilestones[monthKey()] || {})[day] || null;
}
function getCapsule(day) {
  const saved = getSavedCapsule(day);
  if (saved) return saved;
  return (builtInCapsules[monthKey()] || {})[day] || null;
}

function formatDate(day, monthIndex = state.monthIndex) {
  const m = MONTHS[monthIndex];
  const [y, mm] = m.key.split('-').map(Number);
  const d = new Date(y, mm - 1, day);
  return d.toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' });
}

function getMemory(day) {
  const base = getBuiltInMemory(day);
  const saved = getSavedNote(day);
  const override = saved.note;
  const photo = saved.photo;
  if (!base && !override && !photo) return null;
  if (!base) {
    return {
      date: formatDate(day),
      title: 'A saved moment',
      mood: 'Yours',
      location: 'Your place',
      note: override || 'Photo saved on this device.',
      author: 'Saved on this device',
      cover: photo || '',
      photos: photo ? [photo] : []
    };
  }
  const photos = photo ? [photo, ...base.photos] : (base.photos || []);
  return {
    ...base,
    note: override || base.note,
    author: (override || photo) ? 'Saved on this device (demo)' : base.author,
    cover: photo || base.cover,
    photos
  };
}

function renderCalendar() {
  const m = month();
  document.getElementById('month-label').textContent = m.label;
  document.getElementById('month-sub').textContent = m.key === '2026-12' ? 'A quiet month, full of little things.' : 'A fresh month. Add your first memory.';
  document.getElementById('topbar-month').textContent = m.label;

  grid.innerHTML = '';
  for (let i = 0; i < m.startOffset; i++) {
    const cell = document.createElement('div');
    cell.className = 'day-cell empty';
    grid.appendChild(cell);
  }
  for (let d = 1; d <= m.days; d++) {
    const cell = document.createElement('button');
    cell.className = 'day-cell';
    cell.dataset.day = String(d);
    const mem = getBuiltInMemory(d);
    const saved = getSavedNote(d);
    const cover = saved.photo || (mem && mem.cover);
    if (cover) {
      cell.classList.add('has-photo');
      cell.style.backgroundImage = `url('${cover}')`;
    } else if (saved.note) {
      cell.classList.add('has-note');
    }
    if (m.today === d) cell.classList.add('today');
    if (state.selectedDay === d) cell.classList.add('selected');

    const num = document.createElement('div');
    num.className = 'day-num';
    num.textContent = d;
    cell.appendChild(num);

    const markers = document.createElement('div');
    markers.className = 'day-markers';
    if (mem || saved.note || saved.photo) { const p = document.createElement('span'); p.className = 'pip photo'; markers.appendChild(p); }
    if (getMilestone(d)) { const mm = document.createElement('span'); mm.className = 'pip milestone'; markers.appendChild(mm); }
    if (getCapsule(d)) { const c = document.createElement('span'); c.className = 'pip capsule'; markers.appendChild(c); }
    cell.appendChild(markers);

    cell.addEventListener('click', () => selectDay(d));
    grid.appendChild(cell);
  }
}

function selectDay(day) {
  state.selectedDay = day;
  document.querySelectorAll('.day-cell').forEach(c => c.classList.toggle('selected', Number(c.dataset.day) === day));
  const mem = getMemory(day);
  document.getElementById('modal-date').textContent = formatDate(day);

  if (!mem) {
    document.getElementById('day-date-label').textContent = formatDate(day);
    document.getElementById('day-title').textContent = 'A quiet day';
    document.getElementById('day-mood').textContent = 'No mood yet';
    document.getElementById('day-location').textContent = 'Add a place';
    document.getElementById('day-note').textContent = 'Nothing here yet. Add a photograph, a sentence, or leave this day quiet.';
    document.getElementById('day-author').textContent = '';
    document.getElementById('photo-count').textContent = '0 photos';
    document.getElementById('photo-strip').innerHTML = '';
    document.getElementById('day-cover').style.backgroundImage = "linear-gradient(160deg, #D8C4C8, #A88990)";
  } else {
    document.getElementById('day-date-label').textContent = mem.date;
    document.getElementById('day-title').textContent = mem.title;
    document.getElementById('day-mood').textContent = mem.mood;
    document.getElementById('day-location').textContent = mem.location;
    document.getElementById('day-note').textContent = mem.note;
    document.getElementById('day-author').textContent = mem.author;
    document.getElementById('photo-count').textContent = mem.photos.length + ' photos';
    document.getElementById('day-cover').style.backgroundImage = mem.cover ? `url('${mem.cover}')` : "linear-gradient(160deg, #DCC8CE, #A88990)";

    const strip = document.getElementById('photo-strip');
    strip.innerHTML = '';
    mem.photos.forEach(src => {
      const div = document.createElement('button');
      div.className = 'photo-thumb';
      div.type = 'button';
      div.style.backgroundImage = `url('${src}')`;
      div.addEventListener('click', () => openLightbox(src, mem.date, mem.title));
      strip.appendChild(div);
    });
  }
  renderPerspectives(day);
  renderCapsule(day);
  renderMilestoneBanner(day);
}

function renderMilestoneBanner(day) {
  const ms = getMilestone(day);
  let el = document.getElementById('milestone-banner');
  if (!el) {
    el = document.createElement('div');
    el.id = 'milestone-banner';
    el.className = 'milestone-banner';
    const body = document.querySelector('.day-body');
    body.insertBefore(el, body.firstChild);
  }
  if (ms) {
    el.style.display = 'flex';
    el.innerHTML = `<span class="milestone-star">★</span><div><div class="milestone-banner-title">${escapeHtml(ms)}</div><div class="muted small">Marked as a special day</div></div>`;
  } else {
    el.style.display = 'none';
    el.innerHTML = '';
  }
}

function renderPerspectives(day) {
  const alex = document.getElementById('alex-note');
  const miaCard = document.getElementById('mia-card');
  const miaStatus = document.getElementById('mia-status');
  const miaNote = document.getElementById('mia-note');
  const revealBtn = document.getElementById('reveal-mia-btn');

  const defaults = {
    '2026-12-12': { alex: '“I loved how easy today felt. No plans, just us.”', mia: '“My favorite part was watching old photos with you and forgetting the time.”' },
    '2026-12-2': { alex: '“Small morning, big comfort.”', mia: '“I want more slow mornings like this.”' },
    '2026-12-19': { alex: '“You made the whole city feel lighter.”', mia: '“I laughed so much my cheeks hurt.”' },
    '2026-12-22': { alex: '“I hoped the note would make you smile.”', mia: '“It did. I kept it.”' },
    '2027-01-1': { alex: '“New year, same favorite person.”', mia: '“Couldn’t ask for a better start.”' }
  };
  const pair = defaults[keyFor(day)] || { alex: '“I’m glad we had this day.”', mia: '“Me too. I want to remember this.”' };
  alex.textContent = pair.alex;

  const revealed = !!state.perspectivesRevealed[keyFor(day)];
  if (revealed) {
    miaCard.classList.remove('sealed-card');
    miaStatus.textContent = 'Ready';
    miaStatus.className = 'status ready';
    miaNote.textContent = pair.mia;
    miaNote.className = '';
    revealBtn.style.display = 'none';
  } else {
    miaCard.classList.add('sealed-card');
    miaStatus.textContent = 'Sealed';
    miaStatus.className = 'status sealed';
    miaNote.textContent = 'Waiting for Mia to mark ready…';
    miaNote.className = 'sealed-msg';
    revealBtn.style.display = 'inline-flex';
  }
}

function renderCapsule(day) {
  const title = document.getElementById('capsule-title');
  const sub = document.getElementById('capsule-sub');
  const btn = document.getElementById('open-capsule-btn');
  const card = document.getElementById('capsule-card');
  const capsule = getCapsule(day);

  let photo = card.querySelector('.capsule-photo');
  if (!photo) {
    photo = document.createElement('div');
    photo.className = 'capsule-photo';
    card.insertBefore(photo, card.querySelector('.capsule-copy'));
  }
  photo.style.display = 'none';

  if (capsule) {
    const opened = !!state.capsuleOpened[keyFor(day)];
    if (opened) {
      title.textContent = capsule.note ? `“${capsule.note}”` : '“Open this when winter feels long.”';
      sub.textContent = capsule.photo ? 'Capsule opened (demo). Photo revealed.' : 'Capsule opened (demo).';
      if (capsule.photo) photo.style.backgroundImage = `url('${escapeAttr(capsule.photo)}')`;
      if (capsule.photo) photo.style.display = 'block';
      btn.textContent = 'Opened';
      btn.disabled = true;
      card.classList.add('opened');
    } else {
      const d = capsule.revealDate ? formatIsoDate(capsule.revealDate) : 'a future date';
      title.textContent = capsule.title || `A note is waiting for ${d}`;
      sub.textContent = `Hidden until reveal date${capsule.revealDate ? ': ' + d : ''}.`;
      btn.textContent = 'Open demo';
      btn.disabled = false;
      card.classList.remove('opened');
    }
    card.style.display = 'flex';
  } else {
    title.textContent = 'No time capsule for this day';
    sub.textContent = 'Create one to hide a note or photo until a future date.';
    btn.textContent = 'Create (demo)';
    btn.disabled = false;
    card.classList.remove('opened');
    card.style.display = 'flex';
  }
}

function formatIsoDate(iso) {
  const [y,m,d] = iso.split('-').map(Number);
  const dt = new Date(y, m-1, d);
  return dt.toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });
}

function renderDates() {
  const container = document.getElementById('dates-grid');
  const items = [
    { kind: 'Next up', title: 'Our anniversary', date: '2026-12-30', note: 'yearly', highlight: true },
    { kind: 'Trip', title: 'Vienna weekend', date: '2027-02-14', note: '', highlight: false },
    { kind: 'First date', title: 'Where it started', date: '2024-04-08', note: 'yearly', highlight: false },
    { kind: 'Date night', title: 'Pizza place we love', date: '2026-12-08', note: 'every month', highlight: false }
  ];
  // add saved milestones
  const store = getStore();
  Object.keys(store.milestones || {}).forEach(k => {
    const [y,m,d] = k.split('-');
    items.push({ kind: 'Milestone', title: store.milestones[k].title, date: `${y}-${m.padStart(2,'0')}-${d.padStart(2,'0')}`, note: 'saved locally', highlight: false });
  });
  // dedupe by title+date
  const seen = new Set();
  const uniq = items.filter(it => { const id = it.title+'|'+it.date; if (seen.has(id)) return false; seen.add(id); return true; });
  uniq.sort((a,b) => a.date.localeCompare(b.date));

  container.innerHTML = '';
  uniq.forEach(it => {
    const card = document.createElement('div');
    card.className = 'date-card' + (it.highlight ? ' highlight' : '');
    const dt = formatIsoDate(it.date);
    const days = daysUntil(it.date);
    const countdown = (days >= 0 && days <= 120) ? `<div class="countdown">${days} day${days === 1 ? '' : 's'}</div>` : '';
    card.innerHTML = `
      <p class="eyebrow">${escapeHtml(it.kind)}</p>
      <h3>${escapeHtml(it.title)}</h3>
      ${countdown}
      <p class="muted">${dt}${it.note ? ' · ' + escapeHtml(it.note) : ''}</p>
    `;
    container.appendChild(card);
  });
}

function daysUntil(iso) {
  const [y,m,d] = iso.split('-').map(Number);
  const target = new Date(y, m-1, d);
  const now = new Date(2026, 11, 15); // prototype "today"
  return Math.round((target - now) / (1000*60*60*24));
}

function renderMemories() {
  memoryList.innerHTML = '';
  const store = getStore();
  const items = [];
  Object.keys(builtInMemories).forEach(mk => {
    const monthIndex = MONTHS.findIndex(m => m.key === mk);
    Object.keys(builtInMemories[mk]).map(Number).forEach(day => {
      items.push({ monthIndex, day, mem: getMemoryFor(mk, day), saved: !!(store.notes[mk+'-'+day]) });
    });
  });
  // include saved-only notes not in builtins
  Object.keys(store.notes).forEach(k => {
    const [y,mo,d] = k.split('-');
    const mk = y+'-'+mo; const day = Number(d);
    if ((builtInMemories[mk] || {})[day]) return;
    const monthIndex = MONTHS.findIndex(m => m.key === mk);
    if (monthIndex < 0) return;
    const mem = getMemoryFor(mk, day);
    if (mem) items.push({ monthIndex, day, mem, saved: true });
  });
  // dedupe
  const seen = new Set();
  const uniq = [];
  items.forEach(it => { const id = MONTHS[it.monthIndex].key+'-'+it.day; if (seen.has(id)) return; seen.add(id); uniq.push(it); });
  uniq.sort((a,b) => (MONTHS[b.monthIndex].key + String(b.day).padStart(2,'0')).localeCompare(MONTHS[a.monthIndex].key + String(a.day).padStart(2,'0')));

  uniq.forEach(({monthIndex, day, mem, saved}) => {
    const row = document.createElement('div');
    row.className = 'memory-row';
    const thumb = mem.cover || 'https://images.unsplash.com/photo-1518199266791-5375a83190b7?w=600&q=80&auto=format&fit=crop';
    row.innerHTML = `
      <div class="memory-thumb" style="background-image:url('${escapeAttr(thumb)}')"></div>
      <div>
        <div class="memory-date">${escapeHtml(mem.date)}</div>
        <h3>${escapeHtml(mem.title)}</h3>
        <p>${escapeHtml(mem.note)}</p>
      </div>
      <div class="memory-badge">${saved ? 'Saved locally' : 'Demo memory'}</div>
    `;
    row.addEventListener('click', () => {
      state.monthIndex = monthIndex;
      showView('calendar');
      renderCalendar();
      selectDay(day);
      window.scrollTo({ top: 0, behavior: 'smooth' });
    });
    memoryList.appendChild(row);
  });
}

function getMemoryFor(monthKeyStr, day) {
  const prevMonthIndex = state.monthIndex;
  state.monthIndex = MONTHS.findIndex(m => m.key === monthKeyStr);
  const mem = getMemory(day);
  state.monthIndex = prevMonthIndex;
  return mem;
}

function escapeHtml(s) { return String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;'); }
function escapeAttr(s) { return String(s).replaceAll('&','&amp;').replaceAll('"','&quot;').replaceAll('<','&lt;').replaceAll('>','&gt;'); }

function showView(name) {
  document.querySelectorAll('.view').forEach(v => v.classList.remove('active'));
  document.getElementById('view-' + name).classList.add('active');
  document.querySelectorAll('.nav-item').forEach(n => n.classList.toggle('active', n.dataset.view === name));
  document.querySelectorAll('.mobile-nav-item').forEach(n => n.classList.toggle('active', n.dataset.view === name));
  const titles = { calendar: 'Calendar', memories: 'Memories', dates: 'Dates & milestones', us: 'Us' };
  document.getElementById('page-title').textContent = titles[name] || 'Lovely';
}

function showToast(msg) {
  const t = document.getElementById('toast');
  t.textContent = msg;
  t.classList.add('show');
  clearTimeout(showToast._timer);
  showToast._timer = setTimeout(() => t.classList.remove('show'), 1600);
}

function setModalType(type) {
  state.modalType = type;
  document.querySelectorAll('.type-tab').forEach(t => t.classList.toggle('active', t.dataset.type === type));
  document.getElementById('capsule-fields').style.display = type === 'capsule' ? 'block' : 'none';
  document.getElementById('milestone-fields').style.display = type === 'milestone' ? 'block' : 'none';

  const saved = getSavedNote(state.selectedDay);
  const cap = getSavedCapsule(state.selectedDay);
  const ms = getSavedMilestone(state.selectedDay);
  const noteLabel = document.getElementById('note-label');
  const noteInput = document.getElementById('note-input');
  const photoHint = document.getElementById('photo-hint');

  if (type === 'note') {
    noteLabel.textContent = 'Note';
    noteInput.placeholder = getBuiltInMemory(state.selectedDay) && !saved.note ? 'Leave empty to keep the demo note' : 'Write a small memory...';
    noteInput.value = saved.note || '';
    photoHint.textContent = saved.photo ? 'A local photo is already saved for this day (choose file to replace).' : 'Small demo photo saved locally.';
  }
  if (type === 'capsule') {
    noteLabel.textContent = 'Capsule message';
    noteInput.placeholder = 'Write something for future you...';
    noteInput.value = cap ? cap.note || '' : '';
    document.getElementById('reveal-date').value = cap ? cap.revealDate || '' : monthKey() + '-' + String(state.selectedDay).padStart(2,'0');
    photoHint.textContent = cap && cap.photo ? 'A local photo is already hidden in this capsule (choose file to replace).' : 'Small demo photo saved locally.';
  }
  if (type === 'milestone') {
    noteLabel.textContent = 'Note (optional)';
    noteInput.placeholder = 'Add a detail about this day...';
    noteInput.value = saved.note || '';
    document.getElementById('milestone-title').value = ms ? ms.title : (getMilestone(state.selectedDay) || '');
    photoHint.textContent = saved.photo ? 'A local photo is already saved for this day (choose file to replace).' : 'Small demo photo saved locally.';
  }
  document.getElementById('photo-input').value = '';
}

function openModal() {
  document.getElementById('modal-date').textContent = formatDate(state.selectedDay);
  setModalType(getSavedCapsule(state.selectedDay) ? 'capsule' : 'note');
  document.getElementById('save-feedback').textContent = '';
  document.getElementById('add-modal').classList.add('show');
  document.getElementById('note-input').focus();
}
function closeModal() { document.getElementById('add-modal').classList.remove('show'); }

function openLightbox(src, date, title) {
  document.getElementById('lightbox-img').src = src;
  document.getElementById('lightbox-date').textContent = date;
  document.getElementById('lightbox-title').textContent = title;
  document.getElementById('lightbox').classList.add('show');
}
function closeLightbox() { document.getElementById('lightbox').classList.remove('show'); document.getElementById('lightbox-img').src = ''; }

function readFileAsDataUrl(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(reader.result);
    reader.onerror = () => reject(new Error('read failed'));
    reader.readAsDataURL(file);
  });
}

async function saveMemory() {
  const type = state.modalType;
  const value = document.getElementById('note-input').value.trim();
  const file = document.getElementById('photo-input').files[0];
  const store = getStore();
  const k = keyFor(state.selectedDay);
  const existing = getSavedNote(state.selectedDay);
  const cap = getSavedCapsule(state.selectedDay);
  let photo = type === 'capsule' ? (cap ? cap.photo || '' : '') : existing.photo;
  if (file) {
    try { photo = await readFileAsDataUrl(file); } catch { showToast('Could not read photo.'); return; }
  }

  if (type === 'note') {
    if (value || photo) store.notes[k] = { note: value, photo };
    else delete store.notes[k];
  } else if (type === 'capsule') {
    const revealDate = document.getElementById('reveal-date').value;
    if (!revealDate) { showToast('Pick a reveal date'); return; }
    store.capsules[k] = { note: value, photo, revealDate, title: `Time capsule for ${formatIsoDate(revealDate)}` };
    delete state.capsuleOpened[k];
    delete state.perspectivesRevealed[k];
    showToast('Time capsule saved');
  } else if (type === 'milestone') {
    const title = document.getElementById('milestone-title').value.trim();
    if (!title) { showToast('Add a milestone title'); return; }
    store.milestones[k] = { title };
    if (value || photo) store.notes[k] = { note: value, photo };
    showToast('Milestone saved');
  }

  try { saveStore(store); } catch { showToast('Photo too large for demo storage.'); return; }
  renderCalendar();
  renderMemories();
  renderDates();
  selectDay(state.selectedDay);
  document.getElementById('save-feedback').textContent = 'Saved on this device.';
  document.getElementById('sync-state').textContent = 'Saved on this device';
  if (type === 'note') showToast('Memory saved');
  setTimeout(() => { document.getElementById('save-feedback').textContent = ''; document.getElementById('sync-state').textContent = 'Synced'; closeModal(); }, 700);
}

function deleteMemory() {
  const store = getStore();
  const k = keyFor(state.selectedDay);
  delete store.notes[k]; delete store.capsules[k]; delete store.milestones[k];
  delete state.capsuleOpened[k]; delete state.perspectivesRevealed[k];
  saveStore(store);
  renderCalendar();
  renderMemories();
  renderDates();
  selectDay(state.selectedDay);
  closeModal();
  showToast('Demo memory removed');
}

function wire() {
  document.querySelectorAll('.nav-item').forEach(btn => btn.addEventListener('click', () => showView(btn.dataset.view)));
  document.querySelectorAll('.mobile-nav-item').forEach(btn => btn.addEventListener('click', () => showView(btn.dataset.view)));
  document.querySelectorAll('.type-tab').forEach(btn => btn.addEventListener('click', () => setModalType(btn.dataset.type)));

  document.getElementById('add-btn').addEventListener('click', openModal);
  document.getElementById('close-modal').addEventListener('click', closeModal);
  document.getElementById('cancel-modal').addEventListener('click', closeModal);
  document.getElementById('add-modal').addEventListener('click', (e) => { if (e.target.id === 'add-modal') closeModal(); });
  document.getElementById('save-note-btn').addEventListener('click', saveMemory);
  document.getElementById('delete-memory-btn').addEventListener('click', deleteMemory);

  document.getElementById('today-btn').addEventListener('click', () => {
    state.monthIndex = 0; state.selectedDay = MONTHS[0].today || 15;
    showView('calendar'); renderCalendar(); selectDay(state.selectedDay);
  });

  document.getElementById('search').addEventListener('input', (e) => {
    const q = e.target.value.toLowerCase().trim();
    document.querySelectorAll('.memory-row').forEach(row => {
      row.style.display = row.textContent.toLowerCase().includes(q) ? '' : 'none';
    });
    if (q) showView('memories');
  });

  document.getElementById('reveal-mia-btn').addEventListener('click', () => {
    state.perspectivesRevealed[keyFor(state.selectedDay)] = true;
    renderPerspectives(state.selectedDay);
    showToast('Both perspectives revealed');
  });

  document.getElementById('open-capsule-btn').addEventListener('click', () => {
    const cap = getCapsule(state.selectedDay);
    if (cap) {
      state.capsuleOpened[keyFor(state.selectedDay)] = true;
      renderCapsule(state.selectedDay);
      showToast('Time capsule opened');
    } else {
      openModal();
      setModalType('capsule');
      showToast('Create a time capsule');
    }
  });

  const storyModal = document.getElementById('story-modal');
  document.getElementById('open-on-this-day').addEventListener('click', () => storyModal.classList.add('show'));
  document.getElementById('close-story').addEventListener('click', () => storyModal.classList.remove('show'));
  storyModal.addEventListener('click', (e) => { if (e.target.id === 'story-modal') storyModal.classList.remove('show'); });

  document.getElementById('close-lightbox').addEventListener('click', closeLightbox);
  document.getElementById('lightbox').addEventListener('click', (e) => { if (e.target.id === 'lightbox') closeLightbox(); });

  document.getElementById('prev-month').addEventListener('click', () => {
    if (state.monthIndex > 0) { state.monthIndex--; state.selectedDay = 1; renderCalendar(); selectDay(1); showToast(month().label); }
    else showToast('Demo starts at December 2026');
  });
  document.getElementById('next-month').addEventListener('click', () => {
    if (state.monthIndex < MONTHS.length - 1) { state.monthIndex++; state.selectedDay = 1; renderCalendar(); selectDay(1); showToast(month().label); }
    else showToast('Demo ends at January 2027');
  });

  document.getElementById('reset-demo-btn').addEventListener('click', () => {
    localStorage.removeItem(STORAGE_KEY);
    localStorage.removeItem(OLD_KEY);
    localStorage.removeItem('lovely_proto_welcome_seen');
    state.capsuleOpened = {}; state.perspectivesRevealed = {}; state.monthIndex = 0; state.selectedDay = 12;
    renderCalendar(); renderMemories(); renderDates(); selectDay(12); showToast('Demo data reset');
  });

  document.getElementById('export-demo-btn').addEventListener('click', () => {
    const data = { exported_at: new Date().toISOString(), app: 'Lovely prototype demo', store: getStore() };
    const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = 'lovely-demo-export.json';
    a.click();
    URL.revokeObjectURL(a.href);
    showToast('Demo export downloaded');
  });

  function dismissWelcome() {
    localStorage.setItem('lovely_proto_welcome_seen', '1');
    document.getElementById('welcome').classList.remove('show');
  }

  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') { closeModal(); closeLightbox(); document.getElementById('story-modal').classList.remove('show'); dismissWelcome(); }
  });

  const discreetBtn = document.getElementById('discreet-btn');
  discreetBtn.addEventListener('click', () => {
    const on = !document.body.classList.contains('discreet');
    document.body.classList.toggle('discreet', on);
    discreetBtn.setAttribute('aria-pressed', String(on));
    discreetBtn.textContent = on ? 'Discreet on' : 'Discreet';
    showToast(on ? 'Discreet mode on' : 'Discreet mode off');
  });

  const welcome = document.getElementById('welcome');
  const welcomeClose = document.getElementById('welcome-close');
  if (!localStorage.getItem('lovely_proto_welcome_seen')) welcome.classList.add('show');
  welcomeClose.addEventListener('click', dismissWelcome);
  welcome.addEventListener('click', (e) => { if (e.target.id === 'welcome') dismissWelcome(); });
}

wire();
renderCalendar();
renderMemories();
renderDates();
selectDay(12);
