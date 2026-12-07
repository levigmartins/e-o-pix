// Elementos da tela
const abaEntrar = document.querySelector("#aba-entrar");
const abaCriar = document.querySelector("#aba-criar");
const formEntrar = document.querySelector("#form-entrar");
const formCriar = document.querySelector("#form-criar");
const linkCriar = document.querySelector("#link-criar");
const linkEntrar = document.querySelector("#link-entrar");

abaEntrar.addEventListener("click", function () {
    mostrarAba("entrar");
});

abaCriar.addEventListener("click", function () {
    mostrarAba("criar");
});

linkCriar.addEventListener("click", function (event) {
    event.preventDefault();
    mostrarAba("criar");
});

linkEntrar.addEventListener("click", function (event) {
    event.preventDefault();
    mostrarAba("entrar");
});

formEntrar.addEventListener("submit", async function (event) {
    event.preventDefault();

    const email = document.querySelector("#entrar-email").value.trim();
    const password = document.querySelector("#entrar-senha").value.trim();

    const resp = await fetch("/api/auth/login", {
        method: "POST",
        headers: {"Content-Type": "application/json"},
        credentials: "same-origin",
        body: JSON.stringify({email, password})
    });

    const data = await resp.json();
    if (resp.ok) {
        window.location.href = "app.html#grupos";
    } else {
        alert(data.error || "Erro ao entrar. Tente novamente.");
    }
    });

formCriar.addEventListener("submit", async function (event) {
    event.preventDefault();
    const nome = document.querySelector("#criar-nome").value.trim();
    const email = document.querySelector("#criar-email").value.trim();
    const password = document.querySelector("#criar-senha").value.trim();
    const chave_pix = document.querySelector("#criar-pix").value.trim();
    const telefone = document.querySelector("#criar-telefone").value.trim();

    const resp = await fetch("/api/auth/register", {
        method: "POST",
        headers: {"Content-Type": "application/json"},
        credentials: "same-origin",
        body: JSON.stringify({nome, email, password, chave_pix, telefone})
    });

    const data = await resp.json();
    if (resp.ok) {
        window.location.href = "app.html#grupos";
    } else {
        const erros = data.errors ? Object.values(data.errors).flat().join(" ") : "";
        alert(data.error || erros || "Erro ao criar conta. Tente novamente.");
    }
});

/* ------- FUNLÇOES AUXILIARES ------- */

function mostrarAba(aba) {
    const entrarAtivo = aba === "entrar";

    formEntrar.hidden = !entrarAtivo;
    formCriar.hidden = entrarAtivo;

    if (entrarAtivo) {
        abaEntrar.classList.add("ativa");
        abaEntrar.setAttribute("aria-selected", "true");
        abaCriar.classList.remove("ativa");
        abaCriar.setAttribute("aria-selected", "false");
    } else {
        abaCriar.classList.add("ativa");
        abaCriar.setAttribute("aria-selected", "true");
        abaEntrar.classList.remove("ativa");
        abaEntrar.setAttribute("aria-selected", "false");
    }
}

function redirecionarPagina(event) {
    window.location.href = event.target.action;
}