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

const grid = document.getElementById('calendar-grid');
const memoryList = document.getElementById('memory-list');

function renderCalendar() {
  grid.innerHTML = '';
  for (let i = 0; i < startOffset; i++) {
    const cell = document.createElement('div');
    cell.className = 'day-cell empty';
    grid.appendChild(cell);
  }
  for (let d = 1; d <= daysInMonth; d++) {
    const cell = document.createElement('button');
    cell.className = 'day-cell';
    cell.dataset.day = String(d);

    const mem = memories[d];
    if (mem) {
      cell.classList.add('has-photo');
      cell.style.backgroundImage = `url('${mem.cover}')`;
    }
    if (d === today) cell.classList.add('today');
    if (d === 12) cell.classList.add('selected');

    const num = document.createElement('div');
    num.className = 'day-num';
    num.textContent = d;
    cell.appendChild(num);

    const markers = document.createElement('div');
    markers.className = 'day-markers';
    if (mem) {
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
  document.querySelectorAll('.day-cell').forEach(c => c.classList.remove('selected'));
  const cell = document.querySelector(`.day-cell[data-day="${day}"]`);
  if (cell) cell.classList.add('selected');

  const mem = memories[day];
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
    return;
  }

  document.getElementById('day-date-label').textContent = mem.date;
  document.getElementById('day-title').textContent = mem.title;
  document.getElementById('day-mood').textContent = mem.mood;
  document.getElementById('day-location').textContent = mem.location;
  document.getElementById('day-note').textContent = mem.note;
  document.getElementById('day-author').textContent = mem.author;
  document.getElementById('photo-count').textContent = mem.photos.length + ' photos';
  document.getElementById('day-cover').style.backgroundImage = `url('${mem.cover}')`;

  const strip = document.getElementById('photo-strip');
  strip.innerHTML = '';
  mem.photos.forEach(src => {
    const div = document.createElement('div');
    div.className = 'photo-thumb';
    div.style.backgroundImage = `url('${src}')`;
    strip.appendChild(div);
  });
}

function formatDate(day) {
  const d = new Date(2026, 11, day);
  return d.toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' });
}

function renderMemories() {
  memoryList.innerHTML = '';
  Object.keys(memories).map(Number).sort((a,b) => b-a).forEach(day => {
    const mem = memories[day];
    const row = document.createElement('div');
    row.className = 'memory-row';
    row.innerHTML = `
      <div class="memory-thumb" style="background-image:url('${mem.cover}')"></div>
      <div>
        <div class="memory-date">${mem.date}</div>
        <h3>${mem.title}</h3>
        <p>${mem.note}</p>
      </div>
      <div class="memory-badge">On this month</div>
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

document.querySelectorAll('.nav-item').forEach(btn => {
  btn.addEventListener('click', () => showView(btn.dataset.view));
});

document.getElementById('add-btn').addEventListener('click', () => {
  document.getElementById('add-modal').classList.add('show');
});
document.getElementById('close-modal').addEventListener('click', () => {
  document.getElementById('add-modal').classList.remove('show');
});
document.getElementById('add-modal').addEventListener('click', (e) => {
  if (e.target.id === 'add-modal') e.currentTarget.classList.remove('show');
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

renderCalendar();
renderMemories();
selectDay(12);
