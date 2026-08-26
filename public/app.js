(() => {
  const input = document.getElementById('q');
  const list = document.getElementById('suggestions');
  if (!input || !list) return;

  let items = [];
  let activeIndex = -1;
  let debounceTimer;

  const hideSuggestions = () => {
    list.hidden = true;
    list.innerHTML = '';
    items = [];
    activeIndex = -1;
  };

  const renderSuggestions = () => {
    list.innerHTML = '';
    items.forEach((item, index) => {
      const li = document.createElement('li');
      li.textContent = item;
      if (index === activeIndex) li.classList.add('active');
      li.addEventListener('mousedown', (event) => {
        event.preventDefault();
        input.value = item;
        hideSuggestions();
        input.form.submit();
      });
      list.appendChild(li);
    });
    list.hidden = items.length === 0;
  };

  const fetchSuggestions = async (query) => {
    if (!query.trim()) {
      hideSuggestions();
      return;
    }

    const response = await fetch(`/autocomplete?q=${encodeURIComponent(query)}`);
    if (!response.ok) return;

    items = await response.json();
    activeIndex = -1;
    renderSuggestions();
  };

  input.addEventListener('input', () => {
    clearTimeout(debounceTimer);
    debounceTimer = setTimeout(() => fetchSuggestions(input.value), 150);
  });

  input.addEventListener('keydown', (event) => {
    if (list.hidden || items.length === 0) return;

    if (event.key === 'ArrowDown') {
      event.preventDefault();
      activeIndex = (activeIndex + 1) % items.length;
      renderSuggestions();
    } else if (event.key === 'ArrowUp') {
      event.preventDefault();
      activeIndex = activeIndex <= 0 ? items.length - 1 : activeIndex - 1;
      renderSuggestions();
    } else if (event.key === 'Enter' && activeIndex >= 0) {
      event.preventDefault();
      input.value = items[activeIndex];
      hideSuggestions();
      input.form.submit();
    } else if (event.key === 'Escape') {
      hideSuggestions();
    }
  });

  input.addEventListener('blur', () => {
    setTimeout(hideSuggestions, 150);
  });
})();
