async function api(caminho, opcoes = {}) {
    const resp = await fetch('/api' + caminho, {
        method: opcoes.method || 'GET',
        headers: { 'Content-Type': 'application/json' },
        credentials: 'same-origin',
        body: opcoes.body ? JSON.stringify(opcoes.body) : undefined
    });

    if (resp.status === 401) {
        window.location.href = 'login.html';
        return new Promise(() => {});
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
        criadoPorId: g.criado_por_id,
        encerradoEm: g.encerrado_em || null,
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
    const digitos = String(texto ?? '').replace(/\D/g, '');
    return digitos ? Number(digitos) : NaN;
}

function aplicarMascaraDinheiro(input) {
    const digitos = input.value.replace(/\D/g, '').replace(/^0+/, '').slice(0, 11);
    input.value = digitos
        ? (Number(digitos) / 100).toLocaleString('pt-BR', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
        : '';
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
    appState.pagamentos[grupoId] = estado.pagamentos || [];
    aplicarSaldos(grupoId);
    montarFechamento(grupoId);
}

function definirUsuarioLogado(user) {
    appState.usuarioLogado = {
        id: user.id,
        nome: user.nome,
        email: user.email,
        telefone: user.telefone || '',
        chavePix: user.chave_pix,
        membroDesde: user.membro_desde || null,
        iniciais: calcularIniciais(user.nome)
    };

    const elNome = document.querySelector('.user-name');
    const elAvatar = document.querySelector('.user-profile-footer .avatar');
    if (elNome) elNome.textContent = user.nome;
    if (elAvatar) elAvatar.textContent = appState.usuarioLogado.iniciais;
}

// "2026-12-06T20:15:00Z" -> "06/12/2026"
function formatarDataCompleta(dataISO) {
    if (!dataISO) return '';
    const data = new Date(dataISO);
    const dia = String(data.getDate()).padStart(2, '0');
    const mes = String(data.getMonth() + 1).padStart(2, '0');
    return `${dia}/${mes}/${data.getFullYear()}`;
}

function tipoDaChavePix(chave) {
    const texto = String(chave || '');
    if (texto.includes('@')) return 'e-mail';
    if (/^[\d\s().+-]+$/.test(texto)) return 'CPF ou telefone';
    return 'chave aleatória';
}

/**
 * Monta appState.fechamentos[grupoId] no formato que a tela de fechamento usa.
 * - Pendentes: as transferências sugeridas em /saldos (id "de-para").
 * - Pagas: os registros de /pagamentos (id do pagamento, usado no desfazer).
 * Os valores chegam em centavos; aqui viram reais só para exibição.
 */
function montarFechamento(grupoId) {
    const saldos = appState.saldos[grupoId];
    const grupo = appState.grupos.find(g => g.id === grupoId);
    if (!saldos || !grupo) return;

    const despesas = appState.despesas[grupoId] || [];
    const pagamentos = appState.pagamentos[grupoId] || [];

    if (despesas.length === 0 && pagamentos.length === 0) {
        delete appState.fechamentos[grupoId];
        return;
    }

    const euId = appState.usuarioLogado.id;
    const porId = new Map(saldos.membros.map(m => [m.id, m]));
    const nomeDe = id => (porId.get(id) ? porId.get(id).nome : 'Alguém');

    const membros = saldos.membros.map(m => {
        const paleta = paletasGrupo[m.id % paletasGrupo.length];
        return {
            id: m.id,
            nome: m.nome,
            iniciais: calcularIniciais(m.nome || '?'),
            corFundo: paleta.fundo,
            corTexto: paleta.texto,
            pagou: m.pago_centavos / 100,
            consumiu: m.consumido_centavos / 100,
            saldo: m.saldo_centavos / 100,
            isVoce: m.id === euId
        };
    });

    const pendentes = saldos.transferencias.map(t => {
        const chave = porId.get(t.para_id) ? porId.get(t.para_id).chave_pix : '';
        return {
            id: `${t.de_id}-${t.para_id}`,
            devedorId: t.de_id,
            devedorNome: nomeDe(t.de_id),
            credorId: t.para_id,
            credorNome: nomeDe(t.para_id),
            valor: t.valor_centavos / 100,
            valorCentavos: t.valor_centavos,
            status: 'pendente',
            chavePixCredor: chave || '',
            tipoChavePix: tipoDaChavePix(chave)
        };
    });

    const pagas = pagamentos.map(p => ({
        id: String(p.id),
        devedorId: p.de_id,
        devedorNome: p.de_nome || nomeDe(p.de_id),
        credorId: p.para_id,
        credorNome: p.para_nome || nomeDe(p.para_id),
        valor: p.valor_centavos / 100,
        valorCentavos: p.valor_centavos,
        status: 'pago',
        dataPagamento: formatarDataCompleta(p.pago_em)
    }));

    const totalGasto = saldos.total_centavos / 100;

    appState.fechamentos[grupoId] = {
        totalGasto,
        custoMedio: membros.length > 0 ? totalGasto / membros.length : 0,
        qtdDespesas: despesas.length,
        membros,
        transferencias: pendentes.concat(pagas)
    };
}

async function carregarHistorico() {
    const { ok, dados } = await api('/historico');
    if (!ok) return;

    appState.historico = {
        gruposParticipados: dados.resumo.grupos_participados,
        despesasRegistradas: dados.resumo.despesas_registradas,
        totalDividido: dados.resumo.total_dividido_centavos / 100,
        encerrados: dados.encerrados.map(g => ({
            id: String(g.id),
            nome: g.nome,
            encerradoEm: formatarDataCompleta(g.encerrado_em),
            qtdMembros: g.qtd_membros,
            total: g.total_centavos / 100
        }))
    };
}

async function carregarEstadoGrupo(grupoId) {
    const { ok, dados } = await api(`/grupos/${grupoId}/despesas`);
    if (ok) aplicarEstadoGrupo(grupoId, dados);
}
