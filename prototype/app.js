const memories = {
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
};

const milestones = { 8: 'date night', 30: 'anniversary' };
const capsules = { 24: true };
const today = 15; // prototype "today"
const daysInMonth = 31;
const startOffset = 1; // Dec 2026 starts on Tuesday (Mon-first grid => 1 empty cell)
const STORAGE_KEY = 'lovely_proto_notes_v1';

let selectedDay = 12;
let capsuleOpened = false;
let perspectivesRevealed = false;

const grid = document.getElementById('calendar-grid');
const memoryList = document.getElementById('memory-list');

function loadNotes() {
  try { return JSON.parse(localStorage.getItem(STORAGE_KEY) || '{}'); } catch { return {}; }
}
function saveNotes(notes) {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(notes));
}
function normalizeSaved(v) {
  if (!v) return { note: '', photo: '' };
  if (typeof v === 'string') return { note: v, photo: '' };
  return { note: v.note || '', photo: v.photo || '' };
}
function getSaved(day) {
  return normalizeSaved(loadNotes()[String(day)]);
}
function getMemory(day) {
  const base = memories[day];
  const saved = getSaved(day);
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
  const photos = photo ? [photo, ...base.photos] : base.photos;
  return {
    ...base,
    note: override || base.note,
    author: (override || photo) ? 'Saved on this device (demo)' : base.author,
    cover: photo || base.cover,
    photos
  };
}

function renderCalendar() {
  grid.innerHTML = '';
  for (let i = 0; i < startOffset; i++) {
    const cell = document.createElement('div');
    cell.className = 'day-cell empty';
    grid.appendChild(cell);
  }
  const notes = loadNotes();
  for (let d = 1; d <= daysInMonth; d++) {
    const cell = document.createElement('button');
    cell.className = 'day-cell';
    cell.dataset.day = String(d);

    const mem = memories[d];
    const saved = normalizeSaved(notes[String(d)]);
    const cover = saved.photo || (mem && mem.cover);
    if (cover) {
      cell.classList.add('has-photo');
      cell.style.backgroundImage = `url('${cover}')`;
    } else if (saved.note) {
      cell.classList.add('has-note');
    }
    if (d === today) cell.classList.add('today');
    if (d === selectedDay) cell.classList.add('selected');

    const num = document.createElement('div');
    num.className = 'day-num';
    num.textContent = d;
    cell.appendChild(num);

    const markers = document.createElement('div');
    markers.className = 'day-markers';
    if (mem || saved.note || saved.photo) {
      const p = document.createElement('span');
      p.className = 'pip photo';
      markers.appendChild(p);
    }
    if (milestones[d]) {
      const m = document.createElement('span');
      m.className = 'pip milestone';
      markers.appendChild(m);
    }
    if (capsules[d]) {
      const c = document.createElement('span');
      c.className = 'pip capsule';
      markers.appendChild(c);
    }
    cell.appendChild(markers);

    cell.addEventListener('click', () => selectDay(d));
    grid.appendChild(cell);
  }
}

function selectDay(day) {
  selectedDay = day;
  capsuleOpened = false;
  perspectivesRevealed = false;
  document.querySelectorAll('.day-cell').forEach(c => c.classList.toggle('selected', Number(c.dataset.day) === day));
  const cell = document.querySelector(`.day-cell[data-day="${day}"]`);
  if (cell) cell.classList.add('selected');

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
      const div = document.createElement('div');
      div.className = 'photo-thumb';
      div.style.backgroundImage = `url('${src}')`;
      strip.appendChild(div);
    });
  }

  renderPerspectives(day);
  renderCapsule(day);
}

function renderPerspectives(day) {
  const alex = document.getElementById('alex-note');
  const miaCard = document.getElementById('mia-card');
  const miaStatus = document.getElementById('mia-status');
  const miaNote = document.getElementById('mia-note');
  const revealBtn = document.getElementById('reveal-mia-btn');

  const defaults = {
    12: { alex: '“I loved how easy today felt. No plans, just us.”', mia: '“My favorite part was watching old photos with you and forgetting the time.”' },
    2: { alex: '“Small morning, big comfort.”', mia: '“I want more slow mornings like this.”' },
    19: { alex: '“You made the whole city feel lighter.”', mia: '“I laughed so much my cheeks hurt.”' },
    22: { alex: '“I hoped the note would make you smile.”', mia: '“It did. I kept it.”' }
  };
  const pair = defaults[day] || { alex: '“I’m glad we had this day.”', mia: '“Me too. I want to remember this.”' };
  alex.textContent = pair.alex;

  if (perspectivesRevealed) {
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

  if (day === 24 || capsules[day]) {
    if (capsuleOpened) {
      title.textContent = '“Open this when winter feels long.”';
      sub.textContent = 'Inside: a photo and a note from Alex. (Demo reveal)';
      btn.textContent = 'Opened';
      btn.disabled = true;
      card.classList.add('opened');
    } else {
      title.textContent = 'A note is waiting for 24 Dec 2026';
      sub.textContent = 'Hidden until reveal date.';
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

function formatDate(day) {
  const d = new Date(2026, 11, day);
  return d.toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' });
}

function renderMemories() {
  memoryList.innerHTML = '';
  const notes = loadNotes();
  const days = Array.from(new Set([...Object.keys(memories).map(Number), ...Object.keys(notes).map(Number)])).sort((a,b) => b-a);
  days.forEach(day => {
    const mem = getMemory(day);
    if (!mem) return;
    const row = document.createElement('div');
    row.className = 'memory-row';
    const thumb = mem.cover || 'https://images.unsplash.com/photo-1518199266791-5375a83190b7?w=600&q=80&auto=format&fit=crop';
    const saved = normalizeSaved(notes[String(day)]);
    row.innerHTML = `
      <div class="memory-thumb" style="background-image:url('${thumb}')"></div>
      <div>
        <div class="memory-date">${mem.date}</div>
        <h3>${mem.title}</h3>
        <p>${mem.note}</p>
      </div>
      <div class="memory-badge">${(saved.note || saved.photo) ? 'Saved locally' : 'On this month'}</div>
    `;
    row.addEventListener('click', () => {
      showView('calendar');
      selectDay(day);
      window.scrollTo({ top: 0, behavior: 'smooth' });
    });
    memoryList.appendChild(row);
  });
}

function showView(name) {
  document.querySelectorAll('.view').forEach(v => v.classList.remove('active'));
  document.getElementById('view-' + name).classList.add('active');
  document.querySelectorAll('.nav-item').forEach(n => n.classList.toggle('active', n.dataset.view === name));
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

function openModal() {
  document.getElementById('modal-date').textContent = formatDate(selectedDay);
  const saved = getSaved(selectedDay);
  document.getElementById('note-input').value = saved.note || (memories[selectedDay] ? memories[selectedDay].note : '');
  document.getElementById('photo-input').value = '';
  document.getElementById('photo-hint').textContent = saved.photo ? 'A local photo is already saved for this day (choose file to replace).' : 'Small demo photo saved locally.';
  document.getElementById('save-feedback').textContent = '';
  document.getElementById('add-modal').classList.add('show');
  document.getElementById('note-input').focus();
}
function closeModal() {
  document.getElementById('add-modal').classList.remove('show');
}

document.querySelectorAll('.nav-item').forEach(btn => {
  btn.addEventListener('click', () => showView(btn.dataset.view));
});

document.getElementById('add-btn').addEventListener('click', openModal);
document.getElementById('close-modal').addEventListener('click', closeModal);
document.getElementById('cancel-modal').addEventListener('click', closeModal);
document.getElementById('add-modal').addEventListener('click', (e) => {
  if (e.target.id === 'add-modal') closeModal();
});

function readFileAsDataUrl(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(reader.result);
    reader.onerror = () => reject(new Error('read failed'));
    reader.readAsDataURL(file);
  });
}

document.getElementById('save-note-btn').addEventListener('click', async () => {
  const value = document.getElementById('note-input').value.trim();
  const file = document.getElementById('photo-input').files[0];
  const notes = loadNotes();
  const existing = getSaved(selectedDay);
  let photo = existing.photo;
  if (file) {
    try { photo = await readFileAsDataUrl(file); } catch { showToast('Could not read photo.'); return; }
  }
  if (value || photo) notes[String(selectedDay)] = { note: value, photo };
  else delete notes[String(selectedDay)];
  try {
    saveNotes(notes);
  } catch {
    showToast('Photo too large for demo storage.');
    return;
  }
  renderCalendar();
  renderMemories();
  selectDay(selectedDay);
  const fb = document.getElementById('save-feedback');
  fb.textContent = 'Saved on this device.';
  document.getElementById('sync-state').textContent = 'Saved on this device';
  showToast('Memory saved');
  setTimeout(() => { fb.textContent = ''; document.getElementById('sync-state').textContent = 'Synced'; closeModal(); }, 700);
});

document.getElementById('today-btn').addEventListener('click', () => {
  showView('calendar');
  selectDay(today);
});

document.getElementById('search').addEventListener('input', (e) => {
  const q = e.target.value.toLowerCase().trim();
  document.querySelectorAll('.memory-row').forEach(row => {
    row.style.display = row.textContent.toLowerCase().includes(q) ? '' : 'none';
  });
  if (q) showView('memories');
});

document.getElementById('reveal-mia-btn').addEventListener('click', () => {
  perspectivesRevealed = true;
  renderPerspectives(selectedDay);
  showToast('Both perspectives revealed');
});

document.getElementById('open-capsule-btn').addEventListener('click', () => {
  if (selectedDay === 24 || capsules[selectedDay]) {
    capsuleOpened = true;
    renderCapsule(selectedDay);
    showToast('Time capsule opened');
  } else {
    const title = document.getElementById('capsule-title');
    const sub = document.getElementById('capsule-sub');
    title.textContent = 'Capsule composer (demo)';
    sub.textContent = 'In real app: pick reveal date, hide content, optional secret mode.';
    showToast('Capsule composer demo');
  }
});

const storyModal = document.getElementById('story-modal');
document.getElementById('open-on-this-day').addEventListener('click', () => {
  storyModal.classList.add('show');
});
document.getElementById('close-story').addEventListener('click', () => {
  storyModal.classList.remove('show');
});
storyModal.addEventListener('click', (e) => {
  if (e.target.id === 'story-modal') storyModal.classList.remove('show');
});

document.getElementById('prev-month').addEventListener('click', () => showToast('Month navigation comes in real app'));
document.getElementById('next-month').addEventListener('click', () => showToast('Month navigation comes in real app'));

document.getElementById('reset-demo-btn').addEventListener('click', () => {
  localStorage.removeItem(STORAGE_KEY);
  capsuleOpened = false;
  perspectivesRevealed = false;
  renderCalendar();
  renderMemories();
  selectDay(12);
  showToast('Demo data reset');
});

document.getElementById('export-demo-btn').addEventListener('click', () => {
  const data = {
    exported_at: new Date().toISOString(),
    app: 'Lovely prototype demo',
    notes: loadNotes()
  };
  const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'lovely-demo-export.json';
  a.click();
  URL.revokeObjectURL(a.href);
  showToast('Demo export downloaded');
});

renderCalendar();
renderMemories();
selectDay(12);
