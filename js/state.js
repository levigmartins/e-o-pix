/**
 * Estado da aplicacao no navegador. Tudo aqui e preenchido com dados do backend.
 */
const appState = {
    usuarioLogado: { id: null, nome: '', email: '', telefone: '', iniciais: '', chavePix: '', membroDesde: null },
    grupos: [],
    grupoAtivoId: null, // Definido ao entrar em #grupo/:id
    despesas: {},
    saldos: {},
    pagamentos: {},
    pix: {},
    despesasCarregadas: {},
    historico: null,
    carregandoHistorico: false
};

function escaparHtml(texto) {
    return String(texto ?? '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

function formatarMoeda(valor) {
    return new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' }).format(valor);
}

// Montado por montarFechamento() (api.js) a partir dos saldos e pagamentos
// que chegam do backend. A chave é o id do grupo.
appState.fechamentos = {};
