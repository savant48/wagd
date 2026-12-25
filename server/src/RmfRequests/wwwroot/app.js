'use strict';

// Дати показуємо в часовому поясі браузера.
for (const el of document.querySelectorAll('time[datetime]')) {
  const d = new Date(el.dateTime);
  if (!isNaN(d)) el.textContent = d.toLocaleString(document.documentElement.lang, { dateStyle: 'medium', timeStyle: 'short' });
}

const form = document.getElementById('request-form');
if (form) {
  // Форма надсилається через fetch, тому при помилці текст і вибрані скріншоти лишаються на місці.
  const MAX = 10;
  const TYPES = ['image/png', 'image/jpeg', 'image/webp'];
  const input = document.getElementById('files');
  const list = document.getElementById('previews');
  const drop = document.getElementById('drop');
  const button = form.querySelector('button[type=submit]');
  const picked = [];

  const show = (name, text) => { form.querySelector(`[data-error="${name}"]`).textContent = text || ''; };

  const add = files => {
    show('files');
    for (const file of files) {
      if (!TYPES.includes(file.type)) { show('files', `${form.dataset.badfile} (${file.name})`); continue; }
      if (picked.length >= MAX) { show('files', form.dataset.toomany); break; }
      picked.push(file);
      const item = document.createElement('li');
      const img = document.createElement('img');
      img.src = URL.createObjectURL(file);
      img.alt = file.name;
      const remove = document.createElement('button');
      remove.type = 'button';
      remove.textContent = '×';
      remove.title = form.dataset.remove;
      remove.setAttribute('aria-label', `${form.dataset.remove}: ${file.name}`);
      remove.addEventListener('click', () => {
        picked.splice(picked.indexOf(file), 1);
        URL.revokeObjectURL(img.src);
        item.remove();
        show('files');
      });
      item.append(img, remove);
      list.append(item);
    }
  };

  input.addEventListener('change', () => { add(input.files); input.value = ''; });
  const hasFiles = e => e.dataTransfer && e.dataTransfer.types.includes('Files');
  window.addEventListener('dragover', e => { if (hasFiles(e)) { e.preventDefault(); drop.classList.add('over'); } });
  window.addEventListener('dragleave', e => { if (!e.relatedTarget) drop.classList.remove('over'); });
  window.addEventListener('drop', e => {
    if (!hasFiles(e)) return;
    e.preventDefault();
    drop.classList.remove('over');
    add(e.dataTransfer.files);
  });
  document.addEventListener('paste', e => {
    const files = [...(e.clipboardData?.files || [])];
    if (files.length) { e.preventDefault(); add(files); }
  });

  form.addEventListener('submit', async e => {
    e.preventDefault();
    const data = new FormData(form);
    data.delete('Files');
    for (const file of picked) data.append('Files', file);
    const label = button.textContent;
    button.disabled = true;
    button.textContent = form.dataset.sending;
    for (const el of form.querySelectorAll('[data-error]')) el.textContent = '';
    try {
      const response = await fetch(form.action, { method: 'POST', body: data, headers: { Accept: 'application/json' } });
      const result = await response.json();
      if (result.redirect) { location.assign(result.redirect); return; }
      for (const [name, text] of Object.entries(result.errors)) show(name, text);
      form.querySelector('[data-error]:not(:empty)')?.scrollIntoView({ block: 'center' });
    } catch {
      show('form', form.dataset.failed);
      form.scrollIntoView();
    }
    button.disabled = false;
    button.textContent = label;
  });
}
