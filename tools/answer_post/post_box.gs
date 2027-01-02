// The post box for Christine's answers: a script on a private Google Sheet. How to set it up: docs/recipes/answer-sync.md.
// The password is made by setUp() and kept in the script's own properties. Never write it in this file: the repo is public.

var COLUMNS = ['When', 'Device', 'Who asked', 'Question', 'Answer', 'Tag', 'Chapter', 'Id'];

/** Run once by hand: makes the two tabs and the password, and prints the password. */
function setUp() {
  tab_('Answers', COLUMNS);
  tab_('Where she is', ['Device', 'Where', 'Since']);
  var props = PropertiesService.getScriptProperties();
  if (!props.getProperty('sheet')) props.setProperty('sheet', SpreadsheetApp.getActiveSpreadsheet().getId());
  if (!props.getProperty('password')) props.setProperty('password', Utilities.getUuid().replace(/-/g, ''));
  Logger.log('Password: ' + props.getProperty('password'));
}

/** What every copy of the game calls: it leaves its new answers and gets back all there are. */
function doPost(e) {
  var body;
  try { body = JSON.parse(e.postData.contents); } catch (err) { return reply_({ok: false}); }
  var password = PropertiesService.getScriptProperties().getProperty('password');
  if (!password || body.password !== password) return reply_({ok: false});

  var lock = LockService.getScriptLock();
  if (!lock.tryLock(20000)) return reply_({ok: false});
  try {
    var sheet = tab_('Answers', COLUMNS);
    var rows = sheet.getDataRange().getDisplayValues().slice(1);
    var known = {};
    rows.forEach(function (r) { known[r[7]] = true; });
    (body.answers || []).slice(0, 200).forEach(function (a) {
      if (known[a.id]) return;
      known[a.id] = true;
      var row = [a.when, body.device, a.asker, a.question, a.answer, a.tag, a.chapter, a.id].map(words_);
      add_(sheet, row);
      rows.push(row);
    });
    if (body.at) {
      var where = tab_('Where she is', ['Device', 'Where', 'Since']);
      var at = where.getDataRange().getDisplayValues().map(function (r) { return r[0]; }).indexOf(words_(body.device));
      var line = [words_(body.device), words_(body.at), new Date().toISOString().slice(0, 16).replace('T', ' ')];
      if (at > 0) where.getRange(at + 1, 1, 1, 3).setNumberFormat('@').setValues([line]);
      else add_(where, line);
    }
    return reply_({ok: true, answers: rows.filter(function (r) { return r[5]; }).map(function (r) {
      return {when: r[0], question: r[3], tag: r[5]};
    })});
  } finally {
    lock.releaseLock();
  }
}

/** Adds a row as plain text, so that nothing in it is taken for a date or a formula. */
function add_(sheet, row) {
  sheet.getRange(sheet.getLastRow() + 1, 1, 1, row.length).setNumberFormat('@').setValues([row]);
  SpreadsheetApp.flush();
}

function words_(v) { return String(v == null ? '' : v).slice(0, 500); }

function tab_(name, columns) {
  var id = PropertiesService.getScriptProperties().getProperty('sheet');
  var book = id ? SpreadsheetApp.openById(id) : SpreadsheetApp.getActiveSpreadsheet();
  var sheet = book.getSheetByName(name);
  if (!sheet) { sheet = book.insertSheet(name); sheet.appendRow(columns); sheet.setFrozenRows(1); }
  return sheet;
}

function reply_(o) {
  return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
}
