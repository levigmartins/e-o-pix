let socketPhoenix = null;
const canaisGrupo = {};

async function conectarTempoReal() {
    const { ok, dados } = await api('/socket-token');
    if (!ok || typeof Phoenix === 'undefined') return;

    socketPhoenix = new Phoenix.Socket('/socket', { params: { token: dados.token } });
    socketPhoenix.connect();
}

function desconectarTempoReal() {
    if (socketPhoenix) socketPhoenix.disconnect();
    socketPhoenix = null;
}

function acompanharGrupo(grupoId) {
    if (!socketPhoenix || canaisGrupo[grupoId]) return;

    const canal = socketPhoenix.channel(`grupo:${grupoId}`, {});

    canal.on('despesas_atualizadas', payload => {
        aplicarEstadoGrupo(grupoId, payload);
        atualizarTelaDoGrupo(grupoId);
    });

    canal.on('membros_atualizados', payload => {
        salvarGrupoNoEstado(normalizarGrupo(payload.grupo));
        atualizarTelaDoGrupo(grupoId);
    });

    canal.join();
    canaisGrupo[grupoId] = canal;
}

function atualizarTelaDoGrupo(grupoId) {
    const hash = window.location.hash || '#grupos';
    const telaDoGrupo = hash.split('/')[1] === grupoId;

    if (hash !== '#grupos' && !telaDoGrupo) return;

    if (hash.includes('nova-despesa')) {
        document.getElementById('right-sidebar').innerHTML = renderRightSidebarNovaDespesa(grupoId);
        return;
    }

    const elContent = document.getElementById('content-container');
    const posicao = elContent.scrollTop;
    renderizarApp();
    elContent.scrollTop = posicao;
}
