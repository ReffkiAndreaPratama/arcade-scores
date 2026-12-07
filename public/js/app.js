/* Arcade Scores - logika */
(function () {
  'use strict';

  const $ = (sel) => document.querySelector(sel);
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  }[c]));

  async function load() {
    const board = $('#board');
    const game = $('#gameSelect').value;
    try {
      const data = await fetch('/api/scores?game=' + encodeURIComponent(game), { cache: 'no-store' }).then((r) => r.json());
      const scores = data.scores || [];
      board.innerHTML = scores.length
        ? scores.map((s) => `<li><span class="name">${esc(s.name)}</span><span class="score">${esc(s.score)}</span><span class="when">${esc(s.time || '')}</span></li>`).join('')
        : '<li class="empty">Belum ada skor.</li>';
    } catch (err) {
      board.innerHTML = '<li class="empty">Server tidak merespons.</li>';
    }
  }

  $('#refreshBtn').addEventListener('click', load);
  $('#gameSelect').addEventListener('change', load);

  function tickClock() {
    const now = new Date();
    $('#clock').textContent = String(now.getHours()).padStart(2, '0') + ':' + String(now.getMinutes()).padStart(2, '0');
  }

  tickClock();
  setInterval(tickClock, 15000);
  load();
  setInterval(load, 5000);
})();
