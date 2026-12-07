// Tabela de Rotas,mapeia o padrão do hash para as funções de renderização
const rotas = {
    '#grupos': {
        titulo: 'Meus grupos',
        breadcrumb: '<a href="#grupos">Meus grupos</a>',
        renderView: renderViewGrupos,
        renderRightSidebar: renderRightSidebarGrupos,
        acoesHeader: () => `<button class="btn-primary" onclick="document.getElementById('nome-novo-grupo')?.focus(); document.getElementById('form-criar-grupo')?.scrollIntoView({ behavior: 'smooth' });">+ Novo grupo</button>`
    },
    '#grupo/:id': {
        titulo: (params) => {
            const grupo = appState.grupos.find(g => g.id === params.id);
            return grupo ? grupo.nome : 'Grupo';
        },
        breadcrumb: (params) => {
            const grupo = appState.grupos.find(g => g.id === params.id);
            return `<a href="#grupos">Meus grupos</a> / ${grupo ? escaparHtml(grupo.nome) : 'Grupo'}`;
        },
        renderView: (params) => renderViewGrupoAtivo(params.id),
        renderRightSidebar: (params) => renderRightSidebarGrupoAtivo(params.id),
        acoesHeader: (params) => {
            const grupo = appState.grupos.find(g => g.id === params.id);
            if (!grupo) return '';

            // Grupo encerrado é somente leitura: sem convidar, adicionar ou encerrar.
            if (grupo.status === 'encerrado') {
                return `<span class="badge-pago">Encerrado em ${formatarDataCompleta(grupo.encerradoEm)}</span>`;
            }

            const btnEncerrar = grupo.criadoPorId === appState.usuarioLogado.id
                ? `<button class="btn-outline" onclick="encerrarGrupo('${grupo.id}')">Encerrar grupo</button>`
                : '';

            return `
                ${btnEncerrar}
                <button class="btn-outline" onclick="copiarConvite('${grupo.id}', this)">Convidar</button>
                <button class="btn-primary" onclick="window.location.hash='#grupo/${grupo.id}/nova-despesa'">
                    + Adicionar despesa
                </button>
            `;
        }
    },
    '#grupo/:id/nova-despesa': {
        titulo: 'Nova despesa',
        breadcrumb: (params) => {
            const grupo = appState.grupos.find(g => g.id === params.id);
            return `<a href="#grupos">Meus grupos</a> / 
                    <a href="#grupo/${params.id}">${grupo ? escaparHtml(grupo.nome) : 'Grupo'}</a> / 
                    Nova despesa`;
        },
        renderView: (params) => renderViewNovaDespesa(params.id),
        renderRightSidebar: (params) => renderRightSidebarNovaDespesa(params.id),
        acoesHeader: () => ``
    },
    '#fechamento': {
        titulo: (params) => {
            const id = params?.id || appState.grupoAtivoId || (appState.grupos[0] && appState.grupos[0].id) || 'g1';
            const grupo = appState.grupos.find(g => g.id === id);
            return grupo ? `Fechamento · ${grupo.nome}` : 'Fechamento de conta';
        },
        breadcrumb: (params) => {
            const id = params?.id || appState.grupoAtivoId || (appState.grupos[0] && appState.grupos[0].id) || 'g1';
            const grupo = appState.grupos.find(g => g.id === id);
            return `<a href="#grupos">Meus grupos</a> / ${grupo ? `<a href="#grupo/${grupo.id}">${escaparHtml(grupo.nome)}</a> / ` : ''}Fechamento`;
        },
        renderView: (params) => {
            const id = params?.id || appState.grupoAtivoId || (appState.grupos[0] && appState.grupos[0].id) || 'g1';
            return renderViewFechamento(id);
        },
        renderRightSidebar: (params) => {
            const id = params?.id || appState.grupoAtivoId || (appState.grupos[0] && appState.grupos[0].id) || 'g1';
            return renderRightSidebarFechamento(id);
        },
        acoesHeader: () => ``
    },
    '#fechamento/:id': {
        titulo: (params) => {
            const id = params?.id || appState.grupoAtivoId || (appState.grupos[0] && appState.grupos[0].id) || 'g1';
            const grupo = appState.grupos.find(g => g.id === id);
            return grupo ? `Fechamento · ${grupo.nome}` : 'Fechamento de conta';
        },
        breadcrumb: (params) => {
            const id = params?.id || appState.grupoAtivoId || (appState.grupos[0] && appState.grupos[0].id) || 'g1';
            const grupo = appState.grupos.find(g => g.id === id);
            return `<a href="#grupos">Meus grupos</a> / ${grupo ? `<a href="#grupo/${grupo.id}">${escaparHtml(grupo.nome)}</a> / ` : ''}Fechamento`;
        },
        renderView: (params) => renderViewFechamento(params.id),
        renderRightSidebar: (params) => renderRightSidebarFechamento(params.id),
        acoesHeader: () => ``
    },
    '#grupo/:id/fechamento': {
        titulo: (params) => {
            const id = params?.id || appState.grupoAtivoId || (appState.grupos[0] && appState.grupos[0].id) || 'g1';
            const grupo = appState.grupos.find(g => g.id === id);
            return grupo ? `Fechamento · ${grupo.nome}` : 'Fechamento de conta';
        },
        breadcrumb: (params) => {
            const id = params?.id || appState.grupoAtivoId || (appState.grupos[0] && appState.grupos[0].id) || 'g1';
            const grupo = appState.grupos.find(g => g.id === id);
            return `<a href="#grupos">Meus grupos</a> / ${grupo ? `<a href="#grupo/${grupo.id}">${escaparHtml(grupo.nome)}</a> / ` : ''}Fechamento`;
        },
        renderView: (params) => renderViewFechamento(params.id),
        renderRightSidebar: (params) => renderRightSidebarFechamento(params.id),
        acoesHeader: () => ``
    },
    '#perfil': {
        titulo: 'Perfil',
        breadcrumb: '<a href="#perfil">Perfil</a>',
        renderView: renderViewPerfil,
        renderRightSidebar: renderRightSidebarPerfil,
        acoesHeader: () => ``
    }
};


// Resolve a rota atual a partir do hash da URL
function resolverRota() {
    let hash = window.location.hash || '#grupos';

    // rota exata
    if (rotas[hash]) {
        return { rota: rotas[hash], params: {} };
    }

    // rota com 1 parametro
    const partes = hash.split('/').filter(p => p !== '');
    if (partes.length === 2) {
        const rotaBase = partes[0] + '/:id';
        if (rotas[rotaBase]) {
            return { rota: rotas[rotaBase], params: { id: partes[1] } };
        }
    }

    // rota com subrecurso
    if (partes.length === 3) {
        const rotaBase = partes[0] + '/:id/' + partes[2];
        if (rotas[rotaBase]) {
            return { rota: rotas[rotaBase], params: { id: partes[1] } };
        }
    }

    // Fallback
    return { rota: rotas['#grupos'], params: {} };
}

function renderizarApp() {
    const hashDaTela = window.location.hash;

    // "Fechamento" no menu não tem id: vai para o grupo aberto por último
    // ou, se não houver, para o primeiro grupo ativo.
    if (hashDaTela === '#fechamento') {
        const grupo = appState.grupos.find(g => g.id === appState.grupoAtivoId)
            || appState.grupos.find(g => g.status !== 'encerrado');
        if (grupo) {
            window.location.hash = `#fechamento/${grupo.id}`;
            return;
        }
    }

    // O histórico do perfil é buscado toda vez que a tela é aberta.
    if (hashDaTela === '#perfil' && !appState.carregandoHistorico) {
        appState.carregandoHistorico = true;
        carregarHistorico()
            .catch(() => {})
            .then(() => {
                if (window.location.hash === '#perfil') renderizarApp();
                appState.carregandoHistorico = false;
            });
    }

    const { rota, params } = resolverRota();

    if (params && params.id) {
        appState.grupoAtivoId = params.id;

        if (!appState.despesasCarregadas[params.id] && appState.grupos.some(g => g.id === params.id)) {
            appState.despesasCarregadas[params.id] = true;
            acompanharGrupo(params.id);
            carregarEstadoGrupo(params.id).then(() => atualizarTelaDoGrupo(params.id));
        }
    }

    const elBreadcrumb = document.getElementById('breadcrumb');
    const elPageTitle = document.getElementById('page-title');
    const elHeaderActions = document.getElementById('header-actions');
    const elContent = document.getElementById('content-container');
    const elRightSidebar = document.getElementById('right-sidebar');
    const navItems = document.querySelectorAll('.nav-item');

    elPageTitle.textContent = typeof rota.titulo === 'function' ? rota.titulo(params) : rota.titulo;
    elBreadcrumb.innerHTML = typeof rota.breadcrumb === 'function' ? rota.breadcrumb(params) : rota.breadcrumb;
    elHeaderActions.innerHTML = typeof rota.acoesHeader === 'function' ? rota.acoesHeader(params) : '';

    elContent.innerHTML = rota.renderView(params);

    elRightSidebar.innerHTML = rota.renderRightSidebar(params);

    const hashAtual = window.location.hash || '#grupos';
    navItems.forEach(item => {
        const rotaItem = item.getAttribute('data-rota');
        const isFechamento = rotaItem === 'fechamento' && hashAtual.includes('fechamento');
        const isGrupos = rotaItem === 'grupos' && hashAtual.startsWith('#grupo') && !hashAtual.includes('fechamento');
        const isPerfil = rotaItem === 'perfil' && hashAtual.startsWith('#perfil');

        if (isFechamento || isGrupos || isPerfil) {
            item.classList.add('active');
        } else {
            item.classList.remove('active');
        }
    });

    const inputData = document.getElementById('data');
    if (inputData && !inputData.value) {
        const hoje = new Date().toISOString().split('T')[0];
        inputData.value = hoje;
    }

    // atualiza a divisao inicial se estiver na tela de nova despesa
    if (window.location.hash.includes('nova-despesa')) {
        const grupoId = params.id;
        setTimeout(() => atualizarDivisao(grupoId), 0);
    }

    elContent.scrollTop = 0;
}

// Event listeners
window.addEventListener('hashchange', renderizarApp);

function obterConvitePendente() {
    const hash = window.location.hash;
    if (hash.startsWith('#convite/')) {
        return decodeURIComponent(hash.substring('#convite/'.length));
    }
    return sessionStorage.getItem('conviteCodigo');
}

document.addEventListener('DOMContentLoaded', async () => {
    const resp = await fetch('/api/me', { credentials: 'same-origin' });
    if (!resp.ok) {
        const codigo = obterConvitePendente();
        if (codigo) sessionStorage.setItem('conviteCodigo', codigo);
        window.location.href = 'login.html';
        return;
    }

    const { user } = await resp.json();
    definirUsuarioLogado(user);

    await Promise.all([carregarGrupos(), conectarTempoReal()]);

    const codigoPendente = obterConvitePendente();
    if (codigoPendente) {
        sessionStorage.removeItem('conviteCodigo');
        const { ok, dados } = await api('/grupos/entrar', { method: 'POST', body: { codigo: codigoPendente } });
        if (ok) {
            const grupo = normalizarGrupo(dados.grupo);
            salvarGrupoNoEstado(grupo);
            window.location.hash = `#grupo/${grupo.id}`;
        } else {
            alert(mensagemDeErro(dados, 'Não foi possível entrar no grupo.'));
            window.location.hash = '#grupos';
        }
        renderizarApp();
    } else if (!window.location.hash) {
        window.location.hash = '#grupos';
    } else {
        renderizarApp();
    }

    
    const btnLogout = document.querySelector('.user-logout');
    if (btnLogout) {
        btnLogout.addEventListener('click', async (event) => {
            event.preventDefault();
            await fetch('/api/auth/logout', {
                method: 'POST',
                credentials: 'same-origin'
            });
            desconectarTempoReal();
            window.location.href = 'login.html';
        });
    }
});