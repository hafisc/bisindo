// Konfirmasi sebelum form dikirim. Dipasang lewat atribut data-confirm,
// bukan onsubmit inline, karena Content-Security-Policy menolak script inline.
document.addEventListener("submit", function (event) {
  var form = event.target;
  var message = form.getAttribute && form.getAttribute("data-confirm");
  if (message && !window.confirm(message)) {
    event.preventDefault();
  }
});
