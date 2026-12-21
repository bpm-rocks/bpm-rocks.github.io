// Filters the package cards as you type. The page works without this.
(function () {
    "use strict";

    var input = document.getElementById("filter");
    var cards = document.querySelectorAll("#package-list .card");
    var status = document.getElementById("filter-status");
    var empty = document.getElementById("filter-empty");

    if (!input || !cards.length) {
        return;
    }

    function update() {
        var words = input.value.toLowerCase().split(/\s+/).filter(Boolean);
        var shown = 0;

        cards.forEach(function (card) {
            var text = card.getAttribute("data-search") || "";
            var match = words.every(function (word) {
                return text.indexOf(word) !== -1;
            });

            card.hidden = !match;

            if (match) {
                shown += 1;
            }
        });

        empty.hidden = shown > 0;
        status.textContent = words.length
            ? shown + " of " + cards.length + " packages shown"
            : "";
    }

    input.addEventListener("input", update);

    // Allow links such as packages/?q=log
    var query = new URLSearchParams(window.location.search).get("q");

    if (query) {
        input.value = query;
    }

    update();
}());
