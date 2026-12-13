// Switches between the Dialogue, Characters, Items, World, Areas, Locations, Events, Quests and Timeline tabs. The tab shows in the
// address (#characters) so a reload stays on it.
"use strict";

function showTab(name) {
  if (!["dialogue", "characters", "items", "world", "areas", "locations", "events", "quests", "timeline"].includes(name)) name = "dialogue";
  document.body.dataset.tab = name;
  for (const b of document.querySelectorAll("#tabs button")) b.classList.toggle("active", b.dataset.tab === name);
  for (const s of document.querySelectorAll(".tab")) s.hidden = s.id !== "tab-" + name;
  if (location.hash.slice(1) !== name) history.replaceState(null, "", name === "dialogue" ? location.pathname + location.search : "#" + name);
  document.title = "Design Editor";
  if (name === "characters") charactersShown();
  else if (name === "items") itemsShown();
  else if (name === "timeline") timelineShown();
  else if (name === "locations") locationsShown();
  else if (name === "world") worldShown();
  else if (name === "areas") areasShown();
  else if (name === "events") eventsShown();
  else if (name === "quests") questsShown();
  else updateStatus();
}
for (const b of document.querySelectorAll("#tabs button")) b.addEventListener("click", () => showTab(b.dataset.tab));
showTab(location.hash.slice(1));
