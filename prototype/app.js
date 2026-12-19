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

const I18N = {
  en: {
    'brand.tag': 'Our days, our story', 'couple.sub': 'Private space · synced',
    'nav.calendar': 'Calendar', 'nav.memories': 'Memories', 'nav.dates': 'Dates', 'nav.us': 'Us',
    'search.placeholder': 'Search memories...', 'action.discreet': 'Discreet', 'action.discreetOn': 'Discreet on',
    'action.today': 'Today', 'action.add': '+ Add memory', 'action.markReady': 'Mark Mia ready (demo)',
    'action.openMemory': 'Open memory', 'action.exportDemo': 'Export demo JSON', 'action.resetDemo': 'Reset local demo',
    'action.emptyTrash': 'Empty trash (demo)', 'action.delete': 'Delete', 'action.cancel': 'Cancel',
    'action.saveMemory': 'Save memory', 'action.createCapsule': 'Create (demo)', 'action.openCapsuleDemo': 'Open demo',
    'action.opened': 'Opened',
    'week.mon': 'Mon', 'week.tue': 'Tue', 'week.wed': 'Wed', 'week.thu': 'Thu', 'week.fri': 'Fri', 'week.sat': 'Sat', 'week.sun': 'Sun',
    'legend.photo': 'Photo memory', 'legend.milestone': 'Milestone', 'legend.capsule': 'Time capsule',
    'section.note': 'Shared note', 'section.photos': 'Photos', 'section.perspectives': 'Our perspectives', 'section.capsule': 'Time capsule',
    'perspectives.hint': 'private until both ready',
    'memories.title': 'On this day & memories', 'memories.sub': 'Revisit moments you saved together.',
    'onthisday.badge': 'On this day · 1 year ago', 'onthisday.title': 'The walk that became a tradition',
    'onthisday.body': 'You grabbed hot chocolate and walked until the streets got quiet. A small day that still feels warm.',
    'onthisday.saved': 'Saved memory · 1 year ago',
    'dates.title': 'Dates & milestones', 'dates.sub': 'The big days, and the sweet little ones.',
    'us.title': 'Us', 'us.sub': 'Private, calm, and just for two.',
    'privacy.title': 'Privacy', 'privacy.sub': 'Discreet notifications, app lock, export, trash.',
    'privacy.notifications': 'Discreet notifications', 'privacy.previews': 'Hide previews in app switcher', 'privacy.appLock': 'App lock',
    'space.title': 'Space', 'space.sub': 'Two people. One shared story.', 'space.members': 'Members',
    'space.language': 'Language', 'space.theme': 'Appearance', 'space.export': 'Export memories', 'space.demoData': 'Demo data',
    'theme.light': 'Light', 'theme.dark': 'Dark', 'common.on': 'On', 'common.off': 'Off',
    'trash.title': 'Trash', 'trash.sub': 'Deleted demo items stay here until you restore or empty them.',
    'modal.title': 'Add to this day', 'modal.demoSave': 'Demo save: stored on this device (localStorage).',
    'modal.revealDate': 'Reveal date', 'modal.capsuleVisible': 'Partner can see that a capsule exists',
    'modal.milestoneTitle': 'Milestone title', 'modal.milestonePlaceholder': 'e.g. Our anniversary',
    'modal.photo': 'Photo (optional)', 'modal.visibility': 'Visibility',
    'modal.note': 'Note', 'modal.notePlaceholder': 'Write a small memory...', 'modal.keepDemo': 'Leave empty to keep the demo note',
    'modal.photoSaved': 'A local photo is already saved for this day (choose file to replace).', 'modal.photoSmall': 'Small demo photo saved locally.',
    'modal.capsuleMessage': 'Capsule message', 'modal.capsulePlaceholder': 'Write something for future you...',
    'modal.capsuleHiddenPhoto': 'A local photo is already hidden in this capsule (choose file to replace).',
    'modal.noteOptional': 'Note (optional)', 'modal.noteDetail': 'Add a detail about this day...',
    'tab.note': 'Note', 'tab.capsule': 'Time capsule', 'tab.milestone': 'Milestone',
    'visibility.shared': 'Shared', 'visibility.private': 'Only me', 'visibility.sealed': 'Sealed',
    'visibility.secret': 'Secret capsule',
    'welcome.eyebrow': 'Lovely prototype', 'welcome.title': 'Private memory calendar for two.',
    'welcome.body': 'Demo only: data stays in this browser. Try adding a memory, opening the capsule, and switching to Discreet mode.',
    'welcome.start': 'Start exploring',
    'month.dec': 'A quiet month, full of little things.', 'month.jan': 'A fresh month. Add your first memory.',
    'day.quiet': 'A quiet day', 'day.noMood': 'No mood yet', 'day.addPlace': 'Add a place',
    'day.empty': 'Nothing here yet. Add a photograph, a sentence, or leave this day quiet.',
    'photo.zero': '0 photos', 'photo.many': '%n photos', 'photo.one': '1 photo',
    'perspective.defaultAlex': '“I’m glad we had this day.”', 'perspective.defaultMia': '“Me too. I want to remember this.”',
    'perspective.waiting': 'Waiting for Mia to mark ready…', 'perspective.ready': 'Ready', 'perspective.sealed': 'Sealed',
    'capsule.noneTitle': 'No time capsule for this day', 'capsule.noneSub': 'Create one to hide a note or photo until a future date.',
    'capsule.defaultNote': '“Open this when winter feels long.”', 'capsule.openedSub': 'Capsule opened (demo).',
    'capsule.photoRevealed': 'Capsule opened (demo). Photo revealed.', 'capsule.hidden': 'Hidden until reveal date%s.',
    'capsule.hiddenSuffix': ': ', 'capsule.waiting': 'A note is waiting for %s',
    'memory.savedMoment': 'A saved moment', 'memory.yours': 'Yours', 'memory.yourPlace': 'Your place',
    'memory.photoOnly': 'Photo saved on this device.', 'memory.savedDevice': 'Saved on this device',
    'memory.demoMemory': 'Demo memory', 'memory.savedLocally': 'Saved locally',
    'milestone.savedLocally': 'saved locally', 'milestone.yearly': 'yearly', 'milestone.everyMonth': 'every month',
    'milestone.kind': 'Milestone', 'milestone.banner': 'Marked as a special day',
    'milestone.nextUp': 'Next up', 'milestone.anniversary': 'Our anniversary', 'milestone.trip': 'Trip',
    'milestone.vienna': 'Vienna weekend', 'milestone.firstDate': 'First date', 'milestone.started': 'Where it started',
    'milestone.dateNight': 'Date night', 'milestone.pizza': 'Pizza place we love',
    'date.days': '%n days', 'date.day': '1 day',
    'sync.local': 'Saved on this device', 'sync.synced': 'Synced',
    'toast.saved': 'Memory saved', 'toast.capsuleSaved': 'Time capsule saved', 'toast.milestoneSaved': 'Milestone saved',
    'toast.revealed': 'Both perspectives revealed', 'toast.capsuleOpened': 'Time capsule opened',
    'toast.capsuleComposer': 'Capsule composer demo', 'toast.readFailed': 'Could not read photo.',
    'toast.photoLarge': 'Photo too large for demo storage.', 'toast.pickDate': 'Pick a reveal date',
    'toast.milestoneTitle': 'Add a milestone title', 'toast.discreetOn': 'Discreet mode on', 'toast.discreetOff': 'Discreet mode off',
    'toast.monthStart': 'Demo starts at December 2026', 'toast.monthEnd': 'Demo ends at January 2027',
    'toast.reset': 'Demo data reset', 'toast.export': 'Demo export downloaded', 'toast.trashRestored': 'Item restored',
    'toast.trashEmptied': 'Trash emptied', 'toast.nothingToDelete': 'No saved demo content to remove',
    'trash.restore': 'Restore', 'trash.deleteForever': 'Delete forever', 'trash.empty': 'Trash is empty.'
  },
  ro: {
    'brand.tag': 'Zilele noastre, povestea noastră', 'couple.sub': 'Spațiu privat · sincronizat',
    'nav.calendar': 'Calendar', 'nav.memories': 'Amintiri', 'nav.dates': 'Date', 'nav.us': 'Noi',
    'search.placeholder': 'Caută amintiri...', 'action.discreet': 'Discret', 'action.discreetOn': 'Discret activ',
    'action.today': 'Azi', 'action.add': '+ Adaugă amintire', 'action.markReady': 'Marchează Mia gata (demo)',
    'action.openMemory': 'Deschide amintirea', 'action.exportDemo': 'Exportă JSON demo', 'action.resetDemo': 'Resetează demo',
    'action.emptyTrash': 'Golește coșul (demo)', 'action.delete': 'Șterge', 'action.cancel': 'Anulează',
    'action.saveMemory': 'Salvează amintirea', 'action.createCapsule': 'Creează (demo)', 'action.openCapsuleDemo': 'Deschide demo',
    'action.opened': 'Deschisă',
    'week.mon': 'Lun', 'week.tue': 'Mar', 'week.wed': 'Mie', 'week.thu': 'Joi', 'week.fri': 'Vin', 'week.sat': 'Sâm', 'week.sun': 'Dum',
    'legend.photo': 'Amintire foto', 'legend.milestone': 'Eveniment', 'legend.capsule': 'Capsulă temporală',
    'section.note': 'Notă partajată', 'section.photos': 'Fotografii', 'section.perspectives': 'Perspectivele noastre', 'section.capsule': 'Capsulă temporală',
    'perspectives.hint': 'private până când ambele sunt gata',
    'memories.title': 'În această zi și amintiri', 'memories.sub': 'Revezi momentele salvate împreună.',
    'onthisday.badge': 'În această zi · acum 1 an', 'onthisday.title': 'Plimbarea care a devenit tradiție',
    'onthisday.body': 'Ai luat ciocolată caldă și ați mers până s-au liniștit străzile. O zi mică, dar încă caldă.',
    'onthisday.saved': 'Amintire salvată · acum 1 an',
    'dates.title': 'Date și evenimente', 'dates.sub': 'Zilele mari și cele mici, la fel de dragi.',
    'us.title': 'Noi', 'us.sub': 'Privat, calm, doar pentru doi.',
    'privacy.title': 'Confidențialitate', 'privacy.sub': 'Notificări discrete, blocare, export, coș.',
    'privacy.notifications': 'Notificări discrete', 'privacy.previews': 'Ascunde previzualizările', 'privacy.appLock': 'Blocare aplicație',
    'space.title': 'Spațiu', 'space.sub': 'Doi oameni. O singură poveste.', 'space.members': 'Membri',
    'space.language': 'Limbă', 'space.theme': 'Aspect', 'space.export': 'Exportă amintirile', 'space.demoData': 'Date demo',
    'theme.light': 'Luminos', 'theme.dark': 'Întunecat', 'common.on': 'Activ', 'common.off': 'Oprit',
    'trash.title': 'Coș', 'trash.sub': 'Elementele șterse rămân aici până le restaurezi sau le golești.',
    'modal.title': 'Adaugă în această zi', 'modal.demoSave': 'Salvare demo: stocat pe acest dispozitiv (localStorage).',
    'modal.revealDate': 'Data dezvăluirii', 'modal.capsuleVisible': 'Partenerul vede că există o capsulă',
    'modal.milestoneTitle': 'Titlul evenimentului', 'modal.milestonePlaceholder': 'ex. Aniversarea noastră',
    'modal.photo': 'Fotografie (opțional)', 'modal.visibility': 'Vizibilitate',
    'modal.note': 'Notă', 'modal.notePlaceholder': 'Scrie o amintire mică...', 'modal.keepDemo': 'Lasă gol ca să păstrezi nota demo',
    'modal.photoSaved': 'O fotografie locală este deja salvată pentru această zi (alegi fișierul ca să o înlocuiești).', 'modal.photoSmall': 'Fotografie demo mică, salvată local.',
    'modal.capsuleMessage': 'Mesaj pentru capsulă', 'modal.capsulePlaceholder': 'Scrie ceva pentru tine din viitor...',
    'modal.capsuleHiddenPhoto': 'O fotografie locală este deja ascunsă în capsulă (alegi fișierul ca să o înlocuiești).',
    'modal.noteOptional': 'Notă (opțional)', 'modal.noteDetail': 'Adaugă un detaliu despre această zi...',
    'tab.note': 'Notă', 'tab.capsule': 'Capsulă temporală', 'tab.milestone': 'Eveniment',
    'visibility.shared': 'Partajat', 'visibility.private': 'Doar eu', 'visibility.sealed': 'Sigilat',
    'visibility.secret': 'Capsulă secretă',
    'welcome.eyebrow': 'Prototip Lovely', 'welcome.title': 'Calendar privat de amintiri pentru doi.',
    'welcome.body': 'Doar demo: datele rămân în acest browser. Încearcă o amintire, o capsulă și modul discret.',
    'welcome.start': 'Începe explorarea',
    'month.dec': 'O lună liniștită, plină de lucruri mici.', 'month.jan': 'O lună nouă. Adaugă prima amintire.',
    'day.quiet': 'O zi liniștită', 'day.noMood': 'Fără stare', 'day.addPlace': 'Adaugă un loc',
    'day.empty': 'Nimic aici încă. Adaugă o fotografie, o propoziție sau lasă ziua tăcută.',
    'photo.zero': '0 fotografii', 'photo.many': '%n fotografii', 'photo.one': '1 fotografie',
    'perspective.defaultAlex': '„Mă bucur că am avut această zi.”', 'perspective.defaultMia': '„Și eu. Vreau să-mi amintesc.”',
    'perspective.waiting': 'Aștept ca Mia să marcheze gata…', 'perspective.ready': 'Gata', 'perspective.sealed': 'Sigilat',
    'capsule.noneTitle': 'Nicio capsulă pentru această zi', 'capsule.noneSub': 'Creează una pentru a ascunde o notă sau o fotografie până într-o dată viitoare.',
    'capsule.defaultNote': '„Deschide când iarna pare lungă.”', 'capsule.openedSub': 'Capsulă deschisă (demo).',
    'capsule.photoRevealed': 'Capsulă deschisă (demo). Fotografie dezvăluită.',
    'capsule.hidden': 'Ascunsă până la data dezvăluirii%s.', 'capsule.hiddenSuffix': ': ',
    'capsule.waiting': 'O notă așteaptă pentru %s',
    'memory.savedMoment': 'Un moment salvat', 'memory.yours': 'Al tău', 'memory.yourPlace': 'Locul tău',
    'memory.photoOnly': 'Fotografie salvată pe acest dispozitiv.', 'memory.savedDevice': 'Salvat pe acest dispozitiv',
    'memory.demoMemory': 'Amintire demo', 'memory.savedLocally': 'Salvat local',
    'milestone.savedLocally': 'salvat local', 'milestone.yearly': 'anual', 'milestone.everyMonth': 'lunar',
    'milestone.kind': 'Eveniment', 'milestone.banner': 'Marcat ca zi specială',
    'milestone.nextUp': 'Urmează', 'milestone.anniversary': 'Aniversarea noastră', 'milestone.trip': 'Călătorie',
    'milestone.vienna': 'Weekend la Viena', 'milestone.firstDate': 'Prima întâlnire', 'milestone.started': 'Unde a început',
    'milestone.dateNight': 'Seară împreună', 'milestone.pizza': 'Pizzeria noastră preferată',
    'date.days': '%n zile', 'date.day': '1 zi',
    'sync.local': 'Salvat pe acest dispozitiv', 'sync.synced': 'Sincronizat',
    'toast.saved': 'Amintire salvată', 'toast.capsuleSaved': 'Capsulă salvată', 'toast.milestoneSaved': 'Eveniment salvat',
    'toast.revealed': 'Ambele perspective dezvăluite', 'toast.capsuleOpened': 'Capsulă deschisă',
    'toast.capsuleComposer': 'Demo creator capsulă', 'toast.readFailed': 'Fotografia nu a putut fi citită.',
    'toast.photoLarge': 'Fotografia e prea mare pentru demo.', 'toast.pickDate': 'Alege o dată de dezvăluire',
    'toast.milestoneTitle': 'Adaugă un titlu evenimentului', 'toast.discreetOn': 'Mod discret activat', 'toast.discreetOff': 'Mod discret dezactivat',
    'toast.monthStart': 'Demo începe la decembrie 2026', 'toast.monthEnd': 'Demo se termină la ianuarie 2027',
    'toast.reset': 'Datele demo au fost resetate', 'toast.export': 'Exportul demo a fost descărcat',
    'toast.trashRestored': 'Element restaurat', 'toast.trashEmptied': 'Coșul a fost golit',
    'toast.nothingToDelete': 'Niciun conținut demo salvat de șters',
    'trash.restore': 'Restaurează', 'trash.deleteForever': 'Șterge definitiv', 'trash.empty': 'Coșul este gol.'
  }
};

function t(key, vars = {}) {
  let value = I18N[currentLang]?.[key] ?? I18N.en[key] ?? key;
  Object.keys(vars).forEach(k => { value = value.replaceAll(`%${k}`, String(vars[k])); });
  return value;
}

function applyI18n() {
  document.documentElement.lang = currentLang;
  document.querySelectorAll('[data-i18n]').forEach(el => { el.textContent = t(el.dataset.i18n); });
  document.querySelectorAll('[data-i18n-placeholder]').forEach(el => { el.placeholder = t(el.dataset.i18nPlaceholder); });
  document.querySelectorAll('[data-lang]').forEach(el => el.classList.toggle('active', el.dataset.lang === currentLang));
  const discreetBtn = document.getElementById('discreet-btn');
  if (discreetBtn && !document.body.classList.contains('discreet')) discreetBtn.textContent = t('action.discreet');
}

let currentLang = localStorage.getItem('lovely_proto_lang') === 'ro' ? 'ro' : 'en';
let currentTheme = localStorage.getItem('lovely_proto_theme') === 'dark' ? 'dark' : 'light';

let state = {
  monthIndex: 0,
  selectedDay: 12,
  capsuleOpened: {},
  perspectivesRevealed: {},
  modalType: 'note',
  visibility: 'shared'
};

const grid = document.getElementById('calendar-grid');
const memoryList = document.getElementById('memory-list');

function month() { return MONTHS[state.monthIndex]; }
function monthKey() { return month().key; }
function keyFor(day) { return monthKey() + '-' + String(day); }

function emptyStore() { return { notes: {}, capsules: {}, milestones: {}, trash: [] }; }

function loadStore() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) return JSON.parse(raw);
  } catch {}
  // migrate old notes
  try {
    const old = JSON.parse(localStorage.getItem(OLD_KEY) || '{}');
    const migrated = emptyStore();
    Object.keys(old).forEach(day => {
      const v = old[day];
      if (typeof v === 'string') migrated.notes['2026-12-' + day] = { note: v, photo: '', visibility: 'shared' };
      else if (v && typeof v === 'object') migrated.notes['2026-12-' + day] = { note: v.note || '', photo: v.photo || '', visibility: 'shared' };
    });
    if (Object.keys(migrated.notes).length) saveStore(migrated);
    return migrated;
  } catch { return emptyStore(); }
}
function saveStore(store) { localStorage.setItem(STORAGE_KEY, JSON.stringify(store)); }
function getStore() {
  const s = loadStore();
  s.notes = s.notes || {}; s.capsules = s.capsules || {}; s.milestones = s.milestones || {}; s.trash = s.trash || [];
  return s;
}
function getSavedNote(day) {
  const v = getStore().notes[keyFor(day)];
  if (!v) return { note: '', photo: '', visibility: 'shared' };
  if (typeof v === 'string') return { note: v, photo: '', visibility: 'shared' };
  return { note: v.note || '', photo: v.photo || '', visibility: v.visibility || 'shared' };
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
      title: t('memory.savedMoment'),
      mood: t('memory.yours'),
      location: t('memory.yourPlace'),
      note: override || t('memory.photoOnly'),
      author: t('memory.savedDevice'),
      cover: photo || '',
      photos: photo ? [photo] : []
    };
  }
  const photos = photo ? [photo, ...base.photos] : (base.photos || []);
  return {
    ...base,
    note: override || base.note,
    author: (override || photo) ? t('memory.savedDevice') : base.author,
    cover: photo || base.cover,
    photos
  };
}

function renderCalendar() {
  const m = month();
  document.getElementById('month-label').textContent = m.label;
  document.getElementById('month-sub').textContent = m.key === '2026-12' ? t('month.dec') : t('month.jan');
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
    document.getElementById('day-title').textContent = t('day.quiet');
    document.getElementById('day-mood').textContent = t('day.noMood');
    document.getElementById('day-location').textContent = t('day.addPlace');
    document.getElementById('day-note').textContent = t('day.empty');
    document.getElementById('day-author').textContent = '';
    document.getElementById('photo-count').textContent = t('photo.zero');
    document.getElementById('photo-strip').innerHTML = '';
    document.getElementById('day-cover').style.backgroundImage = "linear-gradient(160deg, #D8C4C8, #A88990)";
  } else {
    document.getElementById('day-date-label').textContent = mem.date;
    document.getElementById('day-title').textContent = mem.title;
    document.getElementById('day-mood').textContent = mem.mood;
    document.getElementById('day-location').textContent = mem.location;
    document.getElementById('day-note').textContent = mem.note;
    const vis = getSavedNote(day).visibility;
    document.getElementById('day-author').textContent = mem.author + (vis && vis !== 'shared' ? ' · ' + t('visibility.' + vis) : '');
    document.getElementById('photo-count').textContent = mem.photos.length === 0 ? t('photo.zero') : (mem.photos.length === 1 ? t('photo.one') : t('photo.many', { n: mem.photos.length }));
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
    el.innerHTML = `<span class="milestone-star">★</span><div><div class="milestone-banner-title">${escapeHtml(ms)}</div><div class="muted small">${escapeHtml(t('milestone.banner'))}</div></div>`;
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
  const pair = defaults[keyFor(day)] || { alex: t('perspective.defaultAlex'), mia: t('perspective.defaultMia') };
  alex.textContent = pair.alex;

  const revealed = !!state.perspectivesRevealed[keyFor(day)];
  if (revealed) {
    miaCard.classList.remove('sealed-card');
    miaStatus.textContent = t('perspective.ready');
    miaStatus.className = 'status ready';
    miaNote.textContent = pair.mia;
    miaNote.className = '';
    revealBtn.style.display = 'none';
  } else {
    miaCard.classList.add('sealed-card');
    miaStatus.textContent = t('perspective.sealed');
    miaStatus.className = 'status sealed';
    miaNote.textContent = t('perspective.waiting');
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
      title.textContent = capsule.note ? `“${capsule.note}”` : t('capsule.defaultNote');
      sub.textContent = capsule.photo ? t('capsule.photoRevealed') : t('capsule.openedSub');
      if (capsule.photo) photo.style.backgroundImage = `url('${escapeAttr(capsule.photo)}')`;
      if (capsule.photo) photo.style.display = 'block';
      btn.textContent = t('action.opened');
      btn.disabled = true;
      card.classList.add('opened');
    } else {
      const d = capsule.revealDate ? formatIsoDate(capsule.revealDate) : (currentLang === 'ro' ? 'o dată viitoare' : 'a future date');
      title.textContent = capsule.title || t('capsule.waiting', { s: d });
      sub.textContent = t('capsule.hidden', { s: capsule.revealDate ? t('capsule.hiddenSuffix') + d : '' });
      btn.textContent = t('action.openCapsuleDemo');
      btn.disabled = false;
      card.classList.remove('opened');
    }
    card.style.display = 'flex';
  } else {
    title.textContent = t('capsule.noneTitle');
    sub.textContent = t('capsule.noneSub');
    btn.textContent = t('action.createCapsule');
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
    { kind: t('milestone.nextUp'), title: t('milestone.anniversary'), date: '2026-12-30', note: t('milestone.yearly'), highlight: true },
    { kind: t('milestone.trip'), title: t('milestone.vienna'), date: '2027-02-14', note: '', highlight: false },
    { kind: t('milestone.firstDate'), title: t('milestone.started'), date: '2024-04-08', note: t('milestone.yearly'), highlight: false },
    { kind: t('milestone.dateNight'), title: t('milestone.pizza'), date: '2026-12-08', note: t('milestone.everyMonth'), highlight: false }
  ];
  // add saved milestones
  const store = getStore();
  Object.keys(store.milestones || {}).forEach(k => {
    const [y,m,d] = k.split('-');
    items.push({ kind: t('milestone.kind'), title: store.milestones[k].title, date: `${y}-${m.padStart(2,'0')}-${d.padStart(2,'0')}`, note: t('milestone.savedLocally'), highlight: false });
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
    const countdown = (days >= 0 && days <= 120) ? `<div class="countdown">${days === 1 ? t('date.day') : t('date.days', { n: days })}</div>` : '';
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
      <div class="memory-badge">${saved ? t('memory.savedLocally') : t('memory.demoMemory')}</div>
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
  const titles = { calendar: t('nav.calendar'), memories: t('nav.memories'), dates: t('dates.title'), us: t('nav.us') };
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
    noteLabel.textContent = t('modal.note');
    noteInput.placeholder = getBuiltInMemory(state.selectedDay) && !saved.note ? t('modal.keepDemo') : t('modal.notePlaceholder');
    noteInput.value = saved.note || '';
    photoHint.textContent = saved.photo ? t('modal.photoSaved') : t('modal.photoSmall');
    state.visibility = saved.visibility || 'shared';
  }
  if (type === 'capsule') {
    noteLabel.textContent = t('modal.capsuleMessage');
    noteInput.placeholder = t('modal.capsulePlaceholder');
    noteInput.value = cap ? cap.note || '' : '';
    document.getElementById('reveal-date').value = cap ? cap.revealDate || '' : monthKey() + '-' + String(state.selectedDay).padStart(2,'0');
    document.getElementById('capsule-visible').checked = cap ? cap.visibleToPartner !== false : true;
    photoHint.textContent = cap && cap.photo ? t('modal.capsuleHiddenPhoto') : t('modal.photoSmall');
    state.visibility = cap ? (cap.visibility || (cap.visibleToPartner === false ? 'secret' : 'shared')) : 'shared';
  }
  if (type === 'milestone') {
    noteLabel.textContent = t('modal.noteOptional');
    noteInput.placeholder = t('modal.noteDetail');
    noteInput.value = saved.note || '';
    document.getElementById('milestone-title').value = ms ? ms.title : (getMilestone(state.selectedDay) || '');
    photoHint.textContent = saved.photo ? t('modal.photoSaved') : t('modal.photoSmall');
    state.visibility = ms ? ms.visibility || 'shared' : 'shared';
  }
  document.querySelectorAll('.vis-tab').forEach(btn => btn.classList.toggle('active', btn.dataset.visibility === state.visibility));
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
    try { photo = await readFileAsDataUrl(file); } catch { showToast(t('toast.readFailed')); return; }
  }

  if (type === 'note') {
    if (value || photo) store.notes[k] = { note: value, photo, visibility: state.visibility };
    else delete store.notes[k];
  } else if (type === 'capsule') {
    const revealDate = document.getElementById('reveal-date').value;
    if (!revealDate) { showToast(t('toast.pickDate')); return; }
    const visibleToPartner = document.getElementById('capsule-visible').checked;
    const capsuleTitle = currentLang === 'ro' ? `Capsulă pentru ${formatIsoDate(revealDate)}` : `Time capsule for ${formatIsoDate(revealDate)}`;
    store.capsules[k] = {
      note: value, photo, revealDate, title: capsuleTitle, visibleToPartner,
      visibility: visibleToPartner ? state.visibility : 'secret'
    };
    delete state.capsuleOpened[k];
    delete state.perspectivesRevealed[k];
    showToast(t('toast.capsuleSaved'));
  } else if (type === 'milestone') {
    const title = document.getElementById('milestone-title').value.trim();
    if (!title) { showToast(t('toast.milestoneTitle')); return; }
    store.milestones[k] = { title, visibility: state.visibility };
    if (value || photo) store.notes[k] = { note: value, photo, visibility: state.visibility };
    showToast(t('toast.milestoneSaved'));
  }

  try { saveStore(store); } catch { showToast(t('toast.photoLarge')); return; }
  renderCalendar();
  renderMemories();
  renderDates();
  renderTrash();
  selectDay(state.selectedDay);
  document.getElementById('save-feedback').textContent = t('sync.local');
  document.getElementById('sync-state').textContent = t('sync.local');
  if (type === 'note') showToast(t('toast.saved'));
  setTimeout(() => { document.getElementById('save-feedback').textContent = ''; document.getElementById('sync-state').textContent = t('sync.synced'); closeModal(); }, 700);
}

function deleteMemory() {
  const store = getStore();
  const k = keyFor(state.selectedDay);
  const entry = {
    id: `${Date.now()}-${k}`,
    dayKey: k,
    deletedAt: new Date().toISOString(),
    note: store.notes[k] || null,
    capsule: store.capsules[k] || null,
    milestone: store.milestones[k] || null
  };
  if (!entry.note && !entry.capsule && !entry.milestone) {
    closeModal();
    showToast(t('toast.nothingToDelete'));
    return;
  }
  store.trash.unshift(entry);
  delete store.notes[k]; delete store.capsules[k]; delete store.milestones[k];
  delete state.capsuleOpened[k]; delete state.perspectivesRevealed[k];
  saveStore(store);
  renderCalendar();
  renderMemories();
  renderDates();
  renderTrash();
  selectDay(state.selectedDay);
  closeModal();
  showToast(t('toast.saved'));
}

function renderTrash() {
  const container = document.getElementById('trash-list');
  if (!container) return;
  const store = getStore();
  container.innerHTML = '';
  if (!store.trash.length) {
    container.innerHTML = `<p class="muted small">${escapeHtml(t('trash.empty'))}</p>`;
    return;
  }
  store.trash.forEach(entry => {
    const row = document.createElement('div');
    row.className = 'trash-row';
    const label = entry.milestone ? entry.milestone.title : (entry.capsule ? t('tab.capsule') : (entry.note?.note || t('tab.note')));
    row.innerHTML = `
      <div><div class="trash-title">${escapeHtml(label)}</div><div class="muted small">${escapeHtml(entry.dayKey)}</div></div>
      <div class="trash-actions">
        <button class="mini-btn" data-trash-restore="${escapeAttr(entry.id)}">${escapeHtml(t('trash.restore'))}</button>
        <button class="mini-btn danger" data-trash-delete="${escapeAttr(entry.id)}">${escapeHtml(t('trash.deleteForever'))}</button>
      </div>
    `;
    container.appendChild(row);
  });
}

function restoreTrash(id) {
  const store = getStore();
  const index = store.trash.findIndex(item => item.id === id);
  if (index < 0) return;
  const entry = store.trash.splice(index, 1)[0];
  if (entry.note) store.notes[entry.dayKey] = entry.note;
  if (entry.capsule) store.capsules[entry.dayKey] = entry.capsule;
  if (entry.milestone) store.milestones[entry.dayKey] = entry.milestone;
  saveStore(store);
  renderCalendar(); renderMemories(); renderDates(); renderTrash(); selectDay(state.selectedDay);
  showToast(t('toast.trashRestored'));
}

function deleteForever(id) {
  const store = getStore();
  store.trash = store.trash.filter(item => item.id !== id);
  saveStore(store);
  renderTrash();
}

function setTheme(theme) {
  currentTheme = theme;
  document.documentElement.dataset.theme = theme;
  localStorage.setItem('lovely_proto_theme', theme);
  document.querySelectorAll('[data-theme-choice]').forEach(btn => btn.classList.toggle('active', btn.dataset.themeChoice === theme));
}

function setLanguage(lang) {
  currentLang = lang;
  localStorage.setItem('lovely_proto_lang', lang);
  applyI18n();
  renderCalendar(); renderMemories(); renderDates(); renderTrash(); selectDay(state.selectedDay);
}

function wire() {
  document.querySelectorAll('.nav-item').forEach(btn => btn.addEventListener('click', () => showView(btn.dataset.view)));
  document.querySelectorAll('.mobile-nav-item').forEach(btn => btn.addEventListener('click', () => showView(btn.dataset.view)));
  document.querySelectorAll('.type-tab').forEach(btn => btn.addEventListener('click', () => setModalType(btn.dataset.type)));
  document.querySelectorAll('.vis-tab').forEach(btn => btn.addEventListener('click', () => {
    state.visibility = btn.dataset.visibility;
    document.querySelectorAll('.vis-tab').forEach(v => v.classList.toggle('active', v === btn));
  }));

  document.getElementById('add-btn').addEventListener('click', openModal);
  document.getElementById('close-modal').addEventListener('click', closeModal);
  document.getElementById('cancel-modal').addEventListener('click', closeModal);
  document.getElementById('add-modal').addEventListener('click', (e) => { if (e.target.id === 'add-modal') closeModal(); });
  document.getElementById('save-note-btn').addEventListener('click', saveMemory);
  document.getElementById('delete-memory-btn').addEventListener('click', deleteMemory);

  document.getElementById('trash-list').addEventListener('click', (e) => {
    const restore = e.target.closest('[data-trash-restore]');
    const forever = e.target.closest('[data-trash-delete]');
    if (restore) restoreTrash(restore.dataset.trashRestore);
    if (forever) deleteForever(forever.dataset.trashDelete);
  });
  document.getElementById('empty-trash-btn').addEventListener('click', () => {
    const store = getStore();
    store.trash = [];
    saveStore(store);
    renderTrash();
    showToast(t('toast.trashEmptied'));
  });

  document.querySelectorAll('[data-lang]').forEach(btn => btn.addEventListener('click', () => setLanguage(btn.dataset.lang)));
  document.querySelectorAll('[data-theme-choice]').forEach(btn => btn.addEventListener('click', () => setTheme(btn.dataset.themeChoice)));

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
    showToast(t('toast.revealed'));
  });

  document.getElementById('open-capsule-btn').addEventListener('click', () => {
    const cap = getCapsule(state.selectedDay);
    if (cap) {
      state.capsuleOpened[keyFor(state.selectedDay)] = true;
      renderCapsule(state.selectedDay);
      showToast(t('toast.capsuleOpened'));
    } else {
      openModal();
      setModalType('capsule');
      showToast(t('toast.capsuleComposer'));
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
    else showToast(t('toast.monthStart'));
  });
  document.getElementById('next-month').addEventListener('click', () => {
    if (state.monthIndex < MONTHS.length - 1) { state.monthIndex++; state.selectedDay = 1; renderCalendar(); selectDay(1); showToast(month().label); }
    else showToast(t('toast.monthEnd'));
  });

  document.getElementById('reset-demo-btn').addEventListener('click', () => {
    localStorage.removeItem(STORAGE_KEY);
    localStorage.removeItem(OLD_KEY);
    localStorage.removeItem('lovely_proto_welcome_seen');
    state.capsuleOpened = {}; state.perspectivesRevealed = {}; state.monthIndex = 0; state.selectedDay = 12;
    renderCalendar(); renderMemories(); renderDates(); renderTrash(); selectDay(12); showToast(t('toast.reset'));
  });

  document.getElementById('export-demo-btn').addEventListener('click', () => {
    const data = { exported_at: new Date().toISOString(), app: 'Lovely prototype demo', store: getStore() };
    const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = 'lovely-demo-export.json';
    a.click();
    URL.revokeObjectURL(a.href);
    showToast(t('toast.export'));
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
    discreetBtn.textContent = on ? t('action.discreetOn') : t('action.discreet');
    showToast(on ? t('toast.discreetOn') : t('toast.discreetOff'));
  });

  const welcome = document.getElementById('welcome');
  const welcomeClose = document.getElementById('welcome-close');
  if (!localStorage.getItem('lovely_proto_welcome_seen')) welcome.classList.add('show');
  welcomeClose.addEventListener('click', dismissWelcome);
  welcome.addEventListener('click', (e) => { if (e.target.id === 'welcome') dismissWelcome(); });
}

document.documentElement.dataset.theme = currentTheme;
applyI18n();
wire();
renderCalendar();
renderMemories();
renderDates();
renderTrash();
selectDay(12);
