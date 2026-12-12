(() => {
  "use strict";
  const root = document.querySelector("#cubared-assistant");
  if (!root) return;
  const toggle = root.querySelector("#cr-assistant-toggle");
  const panel = root.querySelector("#cr-assistant-panel");
  const close = root.querySelector("#cr-assistant-close");
  const form = root.querySelector("#cr-assistant-form");
  const input = root.querySelector("#cr-assistant-input");
  const send = root.querySelector("#cr-assistant-send");
  const messages = root.querySelector("#cr-assistant-messages");
  const status = root.querySelector("#cr-assistant-status");
  const client = window.cubaRedSupabase;
  const history = [];
  let busy = false;
  let observedSession = null;
  let authReady = false;
  client?.auth.onAuthStateChange((event, session) => {
    observedSession = session || null;
    if (event === "INITIAL_SESSION") authReady = true;
  });

  async function resolveSession() {
    // Supabase may still be restoring persisted auth when the assistant is opened.
    const first = await client.auth.getSession();
    if (first.data?.session) return first.data.session;
    if (observedSession) return observedSession;
    if (!authReady) {
      await new Promise(resolve => {
        const started = Date.now();
        const check = () => {
          if (authReady || observedSession || Date.now() - started >= 2500) resolve();
          else setTimeout(check, 50);
        };
        check();
      });
    }
    const second = await client.auth.getSession();
    return second.data?.session || observedSession || null;
  }

  function addMessage(text, who = "assistant") {
    const item = document.createElement("div");
    item.className = "cr-assistant-message " + (who === "user" ? "is-user" : "is-assistant");
    item.textContent = text;
    messages.appendChild(item);
    messages.scrollTop = messages.scrollHeight;
    return item;
  }
  let typingMessage = null;
  function setBusy(value) {
    busy = value;
    send.disabled = value;
    input.disabled = value;
    send.textContent = value ? "…" : "Enviar";
    root.classList.toggle("is-loading", value);
    if (value && !typingMessage) {
      typingMessage = addMessage("Escribiendo.....");
      typingMessage.classList.add("is-typing");
      status.textContent = "Escribiendo.....";
    } else if (!value && typingMessage) {
      typingMessage.remove();
      typingMessage = null;
    }
  }
  function openPanel() {
    panel.hidden = false;
    toggle.setAttribute("aria-expanded", "true");
    toggle.hidden = true;
    document.body.classList.add("cr-assistant-open");
    document.body.style.overflow = "hidden";
    requestAnimationFrame(() => input.focus());
  }
  function closePanel() {
    panel.hidden = true;
    toggle.hidden = false;
    toggle.setAttribute("aria-expanded", "false");
    document.body.classList.remove("cr-assistant-open");
    document.body.style.overflow = "";
    toggle.focus();
  }
  toggle.addEventListener("click", () => panel.hidden ? openPanel() : closePanel());
  close.addEventListener("click", closePanel);
  document.addEventListener("keydown", event => {
    if (event.key === "Escape" && !panel.hidden) closePanel();
  });

  addMessage("¡Hola! Soy el Asistente de CubaRed. Puedo orientarte sobre tiendas, productos, planes y cómo funciona la plataforma.");
  if (!client) {
    status.textContent = "No se pudo iniciar la conexión de CubaRed.";
    input.disabled = true;
    send.disabled = true;
  }

  form.addEventListener("submit", async event => {
    event.preventDefault();
    if (busy) return;
    const message = input.value.trim();
    if (!message) return;
    if (!client) {
      status.textContent = "No se pudo conectar con CubaRed.";
      return;
    }
    let session = null;
    try { session = await resolveSession(); }
    catch (error) { console.warn("CubaRed assistant session check:", error); }
    if (!session?.user) {
      status.textContent = "No se pudo confirmar tu sesión. Vuelve a intentarlo en unos segundos.";
      addMessage("No pude confirmar tu sesión en este momento. Tu cuenta no se ha cerrado; inténtalo otra vez.");
      return;
    }

    addMessage(message, "user");
    history.push({ role: "user", text: message });
    input.value = "";
    setBusy(true);
    status.textContent = "Escribiendo.....";
    try {
      const { data, error } = await client.functions.invoke("cubared-assistant", {
        body: { message, history: history.slice(0, -1).slice(-8) }
      });
      if (error) throw error;
      if (!data?.answer) throw new Error(data?.error || "No se recibió una respuesta.");
      addMessage(data.answer);
      history.push({ role: "model", text: data.answer });
      if (history.length > 10) history.splice(0, history.length - 10);
      status.textContent = "Respuestas basadas en la información de CubaRed.";
    } catch (error) {
      const messageText = error?.context?.status === 503
        ? "El asistente aún necesita que se configure la clave de Gemini en Supabase."
        : (error?.message || "No pude conectar ahora. Inténtalo de nuevo.");
      addMessage(messageText);
      status.textContent = "No se pudo completar la consulta.";
    } finally {
      setBusy(false);
      input.focus();
    }
  });
})();