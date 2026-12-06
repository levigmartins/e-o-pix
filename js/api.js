async function api(caminho, opcoes = {}) {
    const resp = await fetch('/api' + caminho, {
        method: opcoes.method || 'GET',
        headers: { 'Content-Type': 'application/json' },
        credentials: 'same-origin',
        body: opcoes.body ? JSON.stringify(opcoes.body) : undefined
    });

    if (resp.status === 401) {
        window.location.href = 'login.html';
        throw new Error('Sessão expirada');
    }

    const dados = await resp.json().catch(() => ({}));
    return { ok: resp.ok, status: resp.status, dados };
}

function mensagemDeErro(dados, padrao) {
    if (dados.error) return dados.error;
    if (dados.errors) return Object.values(dados.errors).flat().join(' ');
    return padrao;
}

const paletasGrupo = [
    { fundo: '#FFF3E0', texto: '#E65100' },
    { fundo: '#E3F2FD', texto: '#1565C0' },
    { fundo: '#F3E5F5', texto: '#6A1B9A' },
    { fundo: '#E8F5E9', texto: '#2E7D32' },
    { fundo: '#FCE4EC', texto: '#C2185B' }
];

function calcularIniciais(nome) {
    const palavras = nome.match(/[\p{L}\p{N}]+/gu) || [];
    if (palavras.length === 0) return '?';
    if (palavras.length === 1) return palavras[0].substring(0, 2).toUpperCase();
    return (palavras[0][0] + palavras[1][0]).toUpperCase();
}

function normalizarGrupo(g) {
    const paleta = paletasGrupo[g.id % paletasGrupo.length];
    const anterior = appState.grupos.find(x => x.id === String(g.id));

    return {
        id: String(g.id),
        nome: g.nome,
        descricao: g.descricao || '',
        codigoConvite: g.codigo_convite,
        status: g.status,
        iniciais: calcularIniciais(g.nome),
        corFundo: paleta.fundo,
        corTexto: paleta.texto,
        membros: g.membros.map(m => {
            const p = paletasGrupo[m.id % paletasGrupo.length];
            return { id: m.id, nome: m.nome, iniciais: calcularIniciais(m.nome), corFundo: p.fundo, corTexto: p.texto };
        }),
        saldoUsuario: g.saldo_centavos !== undefined
            ? g.saldo_centavos / 100
            : (anterior ? anterior.saldoUsuario : 0)
    };
}

function salvarGrupoNoEstado(grupo) {
    const indice = appState.grupos.findIndex(g => g.id === grupo.id);
    if (indice >= 0) {
        appState.grupos[indice] = grupo;
    } else {
        appState.grupos.unshift(grupo);
    }
    if (!appState.despesas[grupo.id]) {
        appState.despesas[grupo.id] = [];
    }
    aplicarSaldos(grupo.id);
}

async function carregarGrupos() {
    const { ok, dados } = await api('/grupos');
    if (!ok) return;
    appState.grupos = dados.grupos.map(normalizarGrupo);
    appState.grupos.forEach(g => {
        if (!appState.despesas[g.id]) appState.despesas[g.id] = [];
    });
}

function reaisParaCentavos(texto) {
    const valor = Number(String(texto).replace(',', '.'));
    return Number.isFinite(valor) ? Math.round(valor * 100) : NaN;
}

function normalizarDespesa(d) {
    const euId = appState.usuarioLogado.id;
    return {
        id: d.id,
        data: formatarData(d.data),
        categoria: d.categoria || 'Outros',
        descricao: d.descricao,
        valorTotal: d.valor_centavos / 100,
        tipoDivisao: d.tipo_divisao,
        pagoPor: d.pago_por.id === euId ? 'Você' : d.pago_por.nome,
        participantes: d.participantes.map(p => p.id === euId ? 'Você' : p.nome),
        naoEnvolvido: !d.participantes.some(p => p.id === euId)
    };
}

function aplicarSaldos(grupoId) {
    const saldos = appState.saldos[grupoId];
    const grupo = appState.grupos.find(g => g.id === grupoId);
    if (!saldos || !grupo) return;

    const porId = new Map(saldos.membros.map(m => [m.id, m.saldo_centavos]));
    grupo.membros.forEach(m => {
        m.saldo = (porId.get(m.id) || 0) / 100;
    });
    grupo.saldoUsuario = (porId.get(appState.usuarioLogado.id) || 0) / 100;
}

function aplicarEstadoGrupo(grupoId, estado) {
    appState.despesas[grupoId] = estado.despesas.map(normalizarDespesa);
    appState.saldos[grupoId] = estado.saldos;
    aplicarSaldos(grupoId);
}

async function carregarEstadoGrupo(grupoId) {
    const { ok, dados } = await api(`/grupos/${grupoId}/despesas`);
    if (ok) aplicarEstadoGrupo(grupoId, dados);
}
