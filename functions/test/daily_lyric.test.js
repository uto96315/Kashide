const assert = require('node:assert/strict');
const test = require('node:test');
const {
  backgroundKeyFor,
  choosePost,
  notificationBody,
  tokyoDateId,
} = require('../daily_lyric');

test('tokyo date id uses the Japan calendar date', () => {
  const morningUtc = new Date('2026-12-04T02:30:00.000Z');
  assert.equal(tokyoDateId(morningUtc), '2026-12-04');
  const previousEveningUtc = new Date('2026-12-03T14:59:00.000Z');
  assert.equal(tokyoDateId(previousEveningUtc), '2026-12-03');
});

test('notification body quotes the first lyric line', () => {
  assert.equal(
    notificationBody('雨の窓\n次の行', '曲', '歌手'),
    '今日は「雨の窓」',
  );
  assert.equal(notificationBody('', 'milk', 'aiko'), '今日は milk / aiko');
});

test('background keys stay stable and include the new images', () => {
  assert.equal(backgroundKeyFor('2026-12-04'), backgroundKeyFor('2026-12-04'));
  const keys = new Set();
  for (let day = 1; day <= 60; day += 1) {
    keys.add(backgroundKeyFor(`2026-11-${String(day).padStart(2, '0')}`));
  }
  assert.equal(keys.has('anime_seisyun'), true);
  assert.equal(keys.has('anime_cyusyouga01'), true);
});

test('auto selection skips lyrics already used', () => {
  const posts = [
    { id: 'used', text: '古い歌詞' },
    { id: 'next', text: '新しい歌詞' },
  ];
  assert.equal(choosePost(posts, new Set(['used'])).id, 'next');
});