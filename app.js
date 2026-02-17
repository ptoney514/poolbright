const state = {
  activeScreen: "home",
  availabilityFilter: "all",
  selectedLineupIds: new Set(),
  selectedSuggestion: null,
  selectedPlayerForStatus: null,
  selectedPaymentPlayer: null,
  notesEditing: false,
  players: [
    {
      id: "p1",
      initials: "MK",
      name: "Mike Keller",
      eightSL: 5,
      nineSL: 6,
      singleSL: 5,
      status: "available",
      note: "On time",
      statusUpdated: "2m ago",
      phone: "(555) 224-1111",
      email: "mike@hustlers.com",
      active: true,
      reliability: "Reliable",
      paid: true,
      method: "Venmo",
      amount: 35,
    },
    {
      id: "p2",
      initials: "SR",
      name: "Sarah Rivera",
      eightSL: 4,
      nineSL: 5,
      singleSL: 4,
      status: "available",
      note: "At venue",
      statusUpdated: "5m ago",
      phone: "(555) 889-4129",
      email: "sarah@hustlers.com",
      active: true,
      reliability: "Steady",
      paid: true,
      method: "Cash",
      amount: 35,
    },
    {
      id: "p3",
      initials: "TJ",
      name: "Tom Jenkins",
      eightSL: 6,
      nineSL: 6,
      singleSL: 6,
      status: "unavailable",
      note: "Out sick",
      statusUpdated: "15m ago",
      phone: "(555) 988-1934",
      email: "tom@hustlers.com",
      active: true,
      reliability: "Hot streak",
      paid: false,
      method: "",
      amount: 35,
    },
    {
      id: "p4",
      initials: "AB",
      name: "Ava Brown",
      eightSL: 3,
      nineSL: 4,
      singleSL: 3,
      status: "available",
      note: "Ready",
      statusUpdated: "1m ago",
      phone: "(555) 611-0415",
      email: "ava@hustlers.com",
      active: true,
      reliability: "Reliable",
      paid: true,
      method: "Zelle",
      amount: 35,
    },
    {
      id: "p5",
      initials: "LC",
      name: "Leo Carter",
      eightSL: 7,
      nineSL: 7,
      singleSL: 7,
      status: "maybe",
      note: "Might be 30 min late",
      statusUpdated: "9m ago",
      phone: "(555) 333-9782",
      email: "leo@hustlers.com",
      active: true,
      reliability: "Boom or bust",
      paid: true,
      method: "Cash App",
      amount: 35,
    },
    {
      id: "p6",
      initials: "DM",
      name: "Dani Morales",
      eightSL: 5,
      nineSL: 5,
      singleSL: 5,
      status: "available",
      note: "Confirmed",
      statusUpdated: "3m ago",
      phone: "(555) 550-1404",
      email: "dani@hustlers.com",
      active: true,
      reliability: "Reliable",
      paid: true,
      method: "Venmo",
      amount: 35,
    },
    {
      id: "p7",
      initials: "NG",
      name: "Noah Grant",
      eightSL: 2,
      nineSL: 3,
      singleSL: 2,
      status: "no_response",
      note: "No response yet",
      statusUpdated: "1h ago",
      phone: "(555) 712-7238",
      email: "noah@hustlers.com",
      active: true,
      reliability: "Rookie",
      paid: true,
      method: "Cash",
      amount: 35,
    },
  ],
  activities: [
    "Mike confirmed availability",
    "Sarah paid via Venmo",
    "Tom marked unavailable",
    "Ava accepted lineup invite",
  ],
  messages: [
    { side: "them", text: "I can get there by 7:00." },
    { side: "me", text: "Perfect. Bring league sheet and cue." },
    { side: "them", text: "Got it." },
  ],
  opponents: [
    {
      id: "chalk-breakers",
      name: "Chalk Breakers",
      record: "8-3",
      division: "Bronze West",
      lastResult: "Won 11-9 (Week 4)",
      notes: "Lead player tends to open with safety play. Their SL-7 prefers middle table and short race rhythm.",
      roster: [
        { name: "Erik Shaw", sl: 7, win: 61, trend: "up" },
        { name: "Kelly Moss", sl: 5, win: 52, trend: "flat" },
        { name: "Bryan Lee", sl: 4, win: 47, trend: "down" },
      ],
    },
    {
      id: "corner-kings",
      name: "Corner Kings",
      record: "6-5",
      division: "Bronze West",
      lastResult: "Lost 8-12 (Week 2)",
      notes: "More aggressive break style. Their captain rotates order late if trailing.",
      roster: [
        { name: "Ana Price", sl: 6, win: 58, trend: "up" },
        { name: "Jay Ramos", sl: 3, win: 39, trend: "flat" },
        { name: "Milo Trent", sl: 5, win: 54, trend: "up" },
      ],
    },
  ],
  selectedOpponentId: "chalk-breakers",
};

const els = {
  screens: [...document.querySelectorAll(".screen")],
  tabs: [...document.querySelectorAll(".tab")],
  goButtons: [...document.querySelectorAll("[data-go]")],
  toast: document.getElementById("toast"),
  availabilityAvatarRow: document.getElementById("availability-avatar-row"),
  homePaymentCount: document.getElementById("home-payment-count"),
  homePaymentProgress: document.getElementById("home-payment-progress"),
  activityList: document.getElementById("activity-list"),
  teamSearch: document.getElementById("team-search"),
  rosterList: document.getElementById("roster-list"),
  availabilityFilters: document.getElementById("availability-filters"),
  availabilitySections: document.getElementById("availability-sections"),
  btnSendReminders: document.getElementById("btn-send-reminders"),
  lineupPlayerList: document.getElementById("lineup-player-list"),
  teamTotalText: document.getElementById("team-total-text"),
  teamTotalProgress: document.getElementById("team-total-progress"),
  btnSuggestions: document.getElementById("btn-suggestions"),
  btnManualOrder: document.getElementById("btn-manual-order"),
  suggestionCards: document.getElementById("suggestion-cards"),
  finalLineupTitle: document.getElementById("final-lineup-title"),
  finalLineupList: document.getElementById("final-lineup-list"),
  btnLockLineup: document.getElementById("btn-lock-lineup"),
  paymentsSummary: document.getElementById("payments-summary"),
  paidList: document.getElementById("paid-list"),
  unpaidList: document.getElementById("unpaid-list"),
  btnRemindUnpaid: document.getElementById("btn-remind-unpaid"),
  chatThread: document.getElementById("chat-thread"),
  chatInput: document.getElementById("chat-input"),
  btnSendChat: document.getElementById("btn-send-chat"),
  postAnnouncement: document.getElementById("post-announcement"),
  opponentSelect: document.getElementById("opponent-select"),
  opponentSummary: document.getElementById("opponent-summary"),
  opponentRoster: document.getElementById("opponent-roster"),
  scoutNotes: document.getElementById("scout-notes"),
  scoutNotesInput: document.getElementById("scout-notes-input"),
  btnEditNotes: document.getElementById("btn-edit-notes"),
  btnSaveNotes: document.getElementById("btn-save-notes"),
  sheetOverlay: document.getElementById("sheet-overlay"),
  sheetContent: document.getElementById("sheet-content"),
};

const availabilityOrder = ["available", "maybe", "unavailable", "no_response"];
const availabilityLabel = {
  available: "Available",
  maybe: "Maybe",
  unavailable: "Unavailable",
  no_response: "No response",
};

function showScreen(screen) {
  state.activeScreen = screen;
  els.screens.forEach((node) => node.classList.toggle("active", node.dataset.screen === screen));
  els.tabs.forEach((tab) => {
    const tabScreen = tab.dataset.tab;
    tab.classList.toggle("active", tabScreen === screen || (screen !== "home" && ["availability", "payments", "scout"].includes(screen) && tabScreen === "more") || (["lineup-suggestions", "lineup-confirmation"].includes(screen) && tabScreen === "lineup"));
  });
}

function showToast(message) {
  els.toast.textContent = message;
  els.toast.classList.remove("hidden");
  setTimeout(() => els.toast.classList.add("hidden"), 1700);
}

function openSheet(title, options, onSelect) {
  els.sheetContent.innerHTML = `<h3>${title}</h3>`;
  options.forEach((opt) => {
    const btn = document.createElement("button");
    btn.textContent = opt.label;
    btn.addEventListener("click", () => {
      closeSheet();
      onSelect(opt.value);
    });
    els.sheetContent.append(btn);
  });
  const cancel = document.createElement("button");
  cancel.textContent = "Cancel";
  cancel.addEventListener("click", closeSheet);
  els.sheetContent.append(cancel);
  els.sheetOverlay.classList.remove("hidden");
}

function closeSheet() {
  els.sheetOverlay.classList.add("hidden");
}

function renderHome() {
  const paid = state.players.filter((p) => p.paid).length;
  const totalPlayers = state.players.length;
  const paidPct = Math.round((paid / totalPlayers) * 100);

  els.homePaymentCount.textContent = `${paid} / ${totalPlayers} paid`;
  els.homePaymentProgress.style.width = `${paidPct}%`;

  const availabilityAvatars = state.players
    .map(
      (p) =>
        `<span class="avatar-chip status-${p.status}" title="${p.name}: ${availabilityLabel[p.status]}">${p.initials}</span>`
    )
    .join("");
  els.availabilityAvatarRow.innerHTML = availabilityAvatars;

  els.activityList.innerHTML = state.activities
    .slice(0, 5)
    .map((item) => `<li>${item}</li>`)
    .join("");
}

function renderRoster() {
  const term = els.teamSearch.value.trim().toLowerCase();
  const rows = state.players
    .filter((p) => p.name.toLowerCase().includes(term))
    .map(
      (p) => `
        <button class="player-card" data-player-detail="${p.id}">
          <div class="player-head">
            <div class="player-meta">
              <span class="avatar-chip status-${p.status}">${p.initials}</span>
              <div>
                <strong>${p.name}</strong>
                <div class="mono">SL-${p.eightSL} · SL-${p.nineSL}</div>
              </div>
            </div>
            <span class="status-pill">${p.active ? "Active" : "Inactive"}</span>
          </div>
          <p class="player-sub">📞 ${p.phone} · ✉ ${p.email}</p>
        </button>
      `
    )
    .join("");

  els.rosterList.innerHTML = rows || '<p class="muted">No players match that search.</p>';

  [...els.rosterList.querySelectorAll("[data-player-detail]")].forEach((node) => {
    node.addEventListener("click", () => {
      const player = state.players.find((p) => p.id === node.dataset.playerDetail);
      if (!player) return;
      openSheet(player.name, [
        { label: `Contact: ${player.phone}`, value: "contact" },
        { label: `Skill levels: 8-ball ${player.eightSL}, 9-ball ${player.nineSL}`, value: "skill" },
        { label: "Set as co-captain", value: "cocaptain" },
        { label: player.active ? "Set inactive" : "Set active", value: "active" },
      ], (action) => {
        if (action === "active") {
          player.active = !player.active;
          renderRoster();
          showToast(`${player.name} is now ${player.active ? "active" : "inactive"}`);
        }
        if (action === "cocaptain") showToast(`${player.name} set as co-captain`);
      });
    });
  });
}

function getAvailabilitySections() {
  return availabilityOrder.map((status) => ({
    status,
    title: `${availabilityLabel[status]} (${state.players.filter((p) => p.status === status).length})`,
    players: state.players.filter((p) => p.status === status),
  }));
}

function renderAvailabilityFilters() {
  const filters = [
    { key: "all", label: "All" },
    { key: "available", label: "Available" },
    { key: "maybe", label: "Maybe" },
    { key: "unavailable", label: "Unavailable" },
    { key: "no_response", label: "No response" },
  ];
  els.availabilityFilters.innerHTML = filters
    .map(
      (f) => `<button class="chip-filter ${state.availabilityFilter === f.key ? "active" : ""}" data-filter="${f.key}">${f.label}</button>`
    )
    .join("");

  [...els.availabilityFilters.querySelectorAll("[data-filter]")].forEach((btn) => {
    btn.addEventListener("click", () => {
      state.availabilityFilter = btn.dataset.filter;
      renderAvailability();
    });
  });
}

function renderAvailability() {
  renderAvailabilityFilters();
  const sections = getAvailabilitySections().filter((s) => state.availabilityFilter === "all" || s.status === state.availabilityFilter);
  els.availabilitySections.innerHTML = sections
    .map(
      (section) => `
        <article class="card">
          <h3>${section.title}</h3>
          ${
            section.players.length
              ? section.players
                  .map(
                    (p) => `
                      <button class="player-row" data-status-player="${p.id}">
                        <div class="player-meta">
                          <span class="avatar-chip status-${p.status}">${p.initials}</span>
                          <div>
                            <strong>${p.name}</strong>
                            <div class="player-sub">${p.note} · ${p.statusUpdated}</div>
                          </div>
                        </div>
                        <span class="status-pill ${p.status.replace("_", "-")}">${availabilityLabel[p.status]}</span>
                      </button>
                    `
                  )
                  .join("")
              : '<p class="muted">No players in this status.</p>'
          }
        </article>
      `
    )
    .join("");

  [...els.availabilitySections.querySelectorAll("[data-status-player]")].forEach((row) => {
    row.addEventListener("click", () => {
      const player = state.players.find((p) => p.id === row.dataset.statusPlayer);
      if (!player) return;
      openSheet(`Set status for ${player.name}`, [
        { label: "Available", value: "available" },
        { label: "Maybe", value: "maybe" },
        { label: "Unavailable", value: "unavailable" },
        { label: "No response", value: "no_response" },
      ], (status) => {
        player.status = status;
        player.statusUpdated = "just now";
        player.note = status === "maybe" ? "Might be 30 min late" : status === "unavailable" ? "Unable tonight" : "Confirmed";
        state.activities.unshift(`${player.name.split(" ")[0]} marked ${availabilityLabel[status].toLowerCase()}`);
        refresh();
        showToast(`${player.name}: ${availabilityLabel[status]}`);
      });
    });
  });
}

function lineupPool() {
  return state.players.filter((p) => p.status === "available" || p.status === "maybe");
}

function teamTotal() {
  return [...state.selectedLineupIds].reduce((sum, id) => {
    const player = state.players.find((p) => p.id === id);
    return sum + (player?.singleSL || 0);
  }, 0);
}

function renderLineupBuilder() {
  const pool = lineupPool();
  els.lineupPlayerList.innerHTML = pool
    .map(
      (p) => `
      <label class="player-select player-card">
        <input type="checkbox" data-lineup-player="${p.id}" ${state.selectedLineupIds.has(p.id) ? "checked" : ""} />
        <div>
          <strong>${p.name}</strong>
          <div class="player-sub">SL-${p.singleSL}</div>
        </div>
        <span class="reliability">${p.reliability}</span>
      </label>
    `
    )
    .join("");

  [...els.lineupPlayerList.querySelectorAll("[data-lineup-player]")].forEach((box) => {
    box.addEventListener("change", () => {
      const id = box.dataset.lineupPlayer;
      if (box.checked) state.selectedLineupIds.add(id);
      else state.selectedLineupIds.delete(id);
      renderLineupSummary();
    });
  });

  renderLineupSummary();
}

function renderLineupSummary() {
  const total = teamTotal();
  const count = state.selectedLineupIds.size;
  els.teamTotalText.textContent = `${total} / 23`;
  const pct = Math.min(100, Math.round((total / 23) * 100));
  els.teamTotalProgress.style.width = `${pct}%`;
  els.teamTotalProgress.style.background = total > 23 ? "var(--error)" : count < 5 ? "var(--warning)" : "var(--success)";
}

function buildSuggestions() {
  const selectedPlayers = [...state.selectedLineupIds]
    .map((id) => state.players.find((p) => p.id === id))
    .filter(Boolean);
  if (selectedPlayers.length !== 5) {
    showToast("Select exactly 5 players first");
    return null;
  }

  const sorted = [...selectedPlayers].sort((a, b) => b.singleSL - a.singleSL);
  const balanced = [...selectedPlayers].sort((a, b) => a.singleSL - b.singleSL);
  const mixed = [sorted[0], balanced[0], sorted[2], balanced[1], sorted[1]];

  const opponentSlots = [7, 6, 5, 4, 3];

  const mapMatchups = (players) =>
    players.map((p, i) => {
      const delta = p.singleSL - opponentSlots[i];
      return {
        your: `${p.name.split(" ")[0]} (SL-${p.singleSL})`,
        their: `Opp ${i + 1} (SL-${opponentSlots[i]})`,
        delta,
      };
    });

  return [
    {
      key: "best",
      label: "Best option",
      projected: "+2",
      total: selectedPlayers.reduce((sum, p) => sum + p.singleSL, 0),
      matchups: mapMatchups(sorted),
    },
    {
      key: "balanced",
      label: "Balanced",
      projected: "+1",
      total: selectedPlayers.reduce((sum, p) => sum + p.singleSL, 0),
      matchups: mapMatchups(balanced),
    },
    {
      key: "upside",
      label: "Upside",
      projected: "0",
      total: selectedPlayers.reduce((sum, p) => sum + p.singleSL, 0),
      matchups: mapMatchups(mixed),
    },
  ];
}

function renderLineupSuggestions() {
  const suggestions = buildSuggestions();
  if (!suggestions) return;
  els.suggestionCards.innerHTML = suggestions
    .map(
      (s) => `
      <article class="card">
        <div class="row-between">
          <h3>${s.label}</h3>
          <span class="badge badge-gold">Projected: ${s.projected >= 0 ? "slight edge" : "risk"} (${s.projected})</span>
        </div>
        <p class="mono">Total team SL: ${s.total} / 23</p>
        <div class="stack tight">
          ${s.matchups
            .map(
              (m, i) => `
              <div class="matchup-row row-between">
                <span>Match ${i + 1}: ${m.your} vs ${m.their}</span>
                <strong>${m.delta > 0 ? `+${m.delta}` : m.delta}</strong>
              </div>
            `
            )
            .join("")}
        </div>
        <button class="primary-btn" data-use-suggestion="${s.key}">Use this lineup</button>
      </article>
    `
    )
    .join("");

  [...els.suggestionCards.querySelectorAll("[data-use-suggestion]")].forEach((btn) => {
    btn.addEventListener("click", () => {
      state.selectedSuggestion = suggestions.find((s) => s.key === btn.dataset.useSuggestion);
      renderLineupConfirmation();
      showScreen("lineup-confirmation");
    });
  });
}

function renderLineupConfirmation() {
  if (!state.selectedSuggestion) return;
  els.finalLineupTitle.textContent = `${state.selectedSuggestion.label} · ${state.selectedSuggestion.total} / 23`;
  els.finalLineupList.innerHTML = state.selectedSuggestion.matchups
    .map((m, i) => `<li>Match ${i + 1}: ${m.your} vs ${m.their}</li>`)
    .join("");
}

function renderPayments() {
  const weekly = 35;
  const total = state.players.length * weekly;
  const paidPlayers = state.players.filter((p) => p.paid);
  const unpaidPlayers = state.players.filter((p) => !p.paid);
  const collected = paidPlayers.reduce((sum, p) => sum + p.amount, 0);

  els.paymentsSummary.innerHTML = `<strong>Collected:</strong> $${collected} / $${total} · ${paidPlayers.length} / ${state.players.length} paid`;

  els.paidList.innerHTML = paidPlayers
    .map(
      (p) => `
      <div class="payment-row">
        <div>
          <strong>${p.name}</strong>
          <div class="player-sub">$${p.amount}</div>
        </div>
        <span class="method-pill">${p.method || "Paid"}</span>
      </div>
    `
    )
    .join("");

  els.unpaidList.innerHTML = unpaidPlayers
    .map(
      (p) => `
      <div class="payment-row">
        <div>
          <strong>${p.name}</strong>
          <div class="player-sub">$${weekly}</div>
        </div>
        <button class="mark-paid-btn" data-mark-paid="${p.id}">Mark paid</button>
      </div>
    `
    )
    .join("");

  [...els.unpaidList.querySelectorAll("[data-mark-paid]")].forEach((btn) => {
    btn.addEventListener("click", () => {
      const player = state.players.find((p) => p.id === btn.dataset.markPaid);
      if (!player) return;
      openSheet(`Mark ${player.name} paid`, [
        { label: "Cash", value: "Cash" },
        { label: "Venmo", value: "Venmo" },
        { label: "Zelle", value: "Zelle" },
        { label: "Cash App", value: "Cash App" },
      ], (method) => {
        player.paid = true;
        player.method = method;
        state.activities.unshift(`${player.name.split(" ")[0]} paid via ${method}`);
        refresh();
        showToast(`${player.name} marked paid`);
      });
    });
  });
}

function renderChat() {
  els.chatThread.innerHTML = state.messages
    .map((m) => `<div class="msg ${m.side} ${m.announcement ? "announcement" : ""}">${m.text}</div>`)
    .join("");
  els.chatThread.scrollTop = els.chatThread.scrollHeight;
}

function renderScout() {
  els.opponentSelect.innerHTML = state.opponents
    .map((o) => `<option value="${o.id}" ${o.id === state.selectedOpponentId ? "selected" : ""}>${o.name}</option>`)
    .join("");

  const current = state.opponents.find((o) => o.id === state.selectedOpponentId);
  if (!current) return;

  els.opponentSummary.innerHTML = `
    <h3>${current.name}</h3>
    <p><strong>Record:</strong> ${current.record} · ${current.division}</p>
    <p><strong>Last vs us:</strong> ${current.lastResult}</p>
  `;

  els.opponentRoster.innerHTML = current.roster
    .map(
      (p) => `
      <div class="roster-row">
        <div>
          <strong>${p.name}</strong>
          <div class="player-sub">SL-${p.sl} · Win ${p.win}%</div>
        </div>
        <span class="trend ${p.trend}">${p.trend === "up" ? "↗" : p.trend === "flat" ? "→" : "↘"}</span>
      </div>
    `
    )
    .join("");

  if (!state.notesEditing) {
    els.scoutNotes.classList.remove("hidden");
    els.scoutNotesInput.classList.add("hidden");
    els.btnSaveNotes.classList.add("hidden");
    els.scoutNotes.textContent = current.notes;
  }
}

function refresh() {
  renderHome();
  renderRoster();
  renderAvailability();
  renderLineupBuilder();
  renderPayments();
  renderChat();
  renderScout();
}

els.tabs.forEach((tab) => {
  tab.addEventListener("click", () => showScreen(tab.dataset.tab));
});

els.goButtons.forEach((btn) => {
  btn.addEventListener("click", () => showScreen(btn.dataset.go));
});

els.teamSearch.addEventListener("input", renderRoster);

els.btnSendReminders.addEventListener("click", () => showToast("Reminders sent to no-response players"));

els.btnSuggestions.addEventListener("click", () => {
  const selected = state.selectedLineupIds.size;
  if (selected !== 5) {
    showToast("Pick exactly 5 players to continue");
    return;
  }
  if (teamTotal() > 23) {
    showToast("Lineup exceeds 23-rule");
    return;
  }
  renderLineupSuggestions();
  showScreen("lineup-suggestions");
});

els.btnManualOrder.addEventListener("click", () => showToast("Manual order mode coming next"));

els.btnLockLineup.addEventListener("click", () => {
  showToast("Lineup locked and team notified");
  state.activities.unshift("Lineup locked and posted to team chat");
  showScreen("home");
  refresh();
});

els.btnRemindUnpaid.addEventListener("click", () => showToast("Reminder sent to unpaid players"));

els.btnSendChat.addEventListener("click", () => {
  const text = els.chatInput.value.trim();
  if (!text) return;
  state.messages.push({ side: "me", text, announcement: els.postAnnouncement.checked });
  state.activities.unshift(`Captain posted ${els.postAnnouncement.checked ? "announcement" : "message"}`);
  els.chatInput.value = "";
  els.postAnnouncement.checked = false;
  renderChat();
  showToast("Message sent");
});

els.chatInput.addEventListener("keydown", (event) => {
  if (event.key === "Enter") els.btnSendChat.click();
});

els.opponentSelect.addEventListener("change", () => {
  state.selectedOpponentId = els.opponentSelect.value;
  state.notesEditing = false;
  renderScout();
});

els.btnEditNotes.addEventListener("click", () => {
  const current = state.opponents.find((o) => o.id === state.selectedOpponentId);
  if (!current) return;
  state.notesEditing = true;
  els.scoutNotes.classList.add("hidden");
  els.scoutNotesInput.classList.remove("hidden");
  els.btnSaveNotes.classList.remove("hidden");
  els.scoutNotesInput.value = current.notes;
});

els.btnSaveNotes.addEventListener("click", () => {
  const current = state.opponents.find((o) => o.id === state.selectedOpponentId);
  if (!current) return;
  current.notes = els.scoutNotesInput.value.trim() || current.notes;
  state.notesEditing = false;
  renderScout();
  showToast("Scout notes updated");
});

els.sheetOverlay.addEventListener("click", (event) => {
  if (event.target === els.sheetOverlay) closeSheet();
});

refresh();
showScreen("home");
