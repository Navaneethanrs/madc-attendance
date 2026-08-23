// All attendance sessions are keyed by a plain YYYY-MM-DD string so that
// "today" is unambiguous regardless of server timezone quirks, and so
// dates sort/compare correctly as strings.
function todayString() {
  const d = new Date();
  const yyyy = d.getFullYear();
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${yyyy}-${mm}-${dd}`;
}

function isValidDateString(str) {
  return /^\d{4}-\d{2}-\d{2}$/.test(str);
}

module.exports = { todayString, isValidDateString };
