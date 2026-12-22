// "Generate a prompt" on the Write page. Asks the server for one new prompt
// (PromptGenerator), shows it in place of the current one, and points the
// form's inspiration_id at it so the entry links to the prompt it answers.
// Plain JS on purpose: no new code on jQuery.
(function() {
  document.addEventListener('click', function(event) {
    var button = event.target.closest('.j-generate-prompt');
    if (!button || button.disabled) return;

    var box = button.closest('.s-inspiration');
    var text = box.querySelector('.j-prompt-text');
    var status = box.querySelector('.j-generate-prompt-status');
    var form = button.closest('form');
    var token = document.querySelector('meta[name="csrf-token"]');

    button.disabled = true;
    status.textContent = 'Writing a prompt…';

    fetch(button.dataset.url, {
      method: 'POST',
      credentials: 'same-origin',
      headers: { 'Accept': 'application/json', 'X-CSRF-Token': token ? token.content : '' }
    })
      .then(function(response) {
        return response.json().catch(function() { return {}; }).then(function(data) {
          if (!response.ok || !data.prompt) throw new Error(data.error || 'Something went wrong. Try again in a minute.');
          return data;
        });
      })
      .then(function(data) {
        text.textContent = data.prompt;
        var field = form.querySelector('input[name="entry[inspiration_id]"]');
        if (!field) {
          field = document.createElement('input');
          field.type = 'hidden';
          field.name = 'entry[inspiration_id]';
          form.appendChild(field);
        }
        field.value = data.id;
        status.textContent = '';
      })
      .catch(function(error) { status.textContent = error.message; })
      .finally(function() { button.disabled = false; });
  });
})();
