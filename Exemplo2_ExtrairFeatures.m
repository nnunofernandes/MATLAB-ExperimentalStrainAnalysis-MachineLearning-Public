%% AET | Exemplo 2 — Extrair características dos patamares de carga
% Pergunta: se duas vigas apresentarem a mesma deformação, estarão na mesma
% condição? Testa esta ideia tendo em conta a força aplicada.
%
% 1. Corre o script com as janelas de referência e observa os gráficos.
% 2. Procura dois patamares de condições diferentes com deformações
%    semelhantes. Compara as forças e os resíduos na tabela "features".
% 3. Se tiveres exportado as tuas janelas no Exemplo 1, ativa a opção abaixo.
%    Compara o desvio-padrão e o resíduo de um mesmo patamar nos dois casos.
%
% São necessários sinais_viga_simulados.csv e um CSV de janelas do Exemplo 1,
% na mesma pasta deste script. O exercício usa funções do MATLAB base.

%% 1. Carregar sinais e janelas
pasta = fileparts(mfilename('fullpath'));
usarJanelasDoGrupo = false;
guardarCSV = true;

nomeJanelas = 'janelas_patamares_referencia.csv';
if usarJanelasDoGrupo
    nomeJanelas = 'janelas_patamares.csv';
end
ficheiroSinais = fullfile(pasta, 'sinais_viga_simulados.csv');
ficheiroJanelas = fullfile(pasta, nomeJanelas);
assert(isfile(ficheiroSinais), 'Falta sinais_viga_simulados.csv na pasta do script.');
assert(isfile(ficheiroJanelas), 'Falta %s na pasta do script.', nomeJanelas);
sinais = readtable(ficheiroSinais);
janelas = readtable(ficheiroJanelas);
sinais.EnsaioID = string(sinais.EnsaioID);
sinais.Condicao = string(sinais.Condicao);
janelas.EnsaioID = string(janelas.EnsaioID);

chaves = janelas(:, {'EnsaioID','Patamar'});
assert(height(unique(chaves)) == height(janelas), ...
    'O CSV de janelas tem mais do que uma linha para o mesmo ensaio e patamar.');

%% 2. Resumir cada patamar numa linha
% A janela é [Inicio_s, Fim_s), tal como no Exemplo 1.
% Para cada janela, calcula a força média e duas características da
% deformação: média e desvio-padrão amostral.
features = janelas;
nJanelas = height(janelas);
features.Condicao = strings(nJanelas, 1);
features.NumAmostras = zeros(nJanelas, 1);
features.ForcaMedia_N = zeros(nJanelas, 1);
features.DeformacaoMedia_ue = zeros(nJanelas, 1);
features.DeformacaoDP_ue = zeros(nJanelas, 1);

for linha = 1:nJanelas
    id = janelas.EnsaioID(linha);
    naJanela = sinais.EnsaioID == id & ...
        sinais.Tempo_s >= janelas.Inicio_s(linha) & ...
        sinais.Tempo_s < janelas.Fim_s(linha);
    amostras = sinais(naJanela, :);

    assert(height(amostras) >= 2, ...
        'A janela do ensaio %s, patamar %d, tem menos de duas amostras.', ...
        char(id), janelas.Patamar(linha));
    assert(all(isfinite(amostras.Forca_N)) && all(isfinite(amostras.Deformacao_ue)), ...
        'Há medições inválidas no ensaio %s, patamar %d.', ...
        char(id), janelas.Patamar(linha));
    features.Condicao(linha) = amostras.Condicao(1);
    features.NumAmostras(linha) = height(amostras);
    features.ForcaMedia_N(linha) = mean(amostras.Forca_N);
    features.DeformacaoMedia_ue(linha) = mean(amostras.Deformacao_ue);
    features.DeformacaoDP_ue(linha) = std(amostras.Deformacao_ue);
end

%% 3. Separar ensaios e construir a referência carga–deformação
% Reserva oito ensaios completos para teste, quatro de cada condição.
% Todos os patamares do mesmo ensaio ficam no mesmo conjunto.
idsTeste = ["E03","E06","E11","E14","E19","E22","E23","E24"];
emTeste = ismember(features.EnsaioID, idsTeste);
features.Conjunto = repmat("treino", nJanelas, 1);
features.Conjunto(emTeste) = "teste";

eReferencia = features.Condicao == "referencia";
ajustarReta = eReferencia & ~emTeste;
assert(numel(unique(features.ForcaMedia_N(ajustarReta))) >= 2, ...
    'São necessários pelo menos dois níveis de força na referência de treino.');

% Ajusta a reta apenas aos patamares de referência do conjunto de treino.
% polyfit devolve [declive, ordenada na origem] para um polinómio de grau 1.
coef = polyfit(features.ForcaMedia_N(ajustarReta), ...
    features.DeformacaoMedia_ue(ajustarReta), 1);
features.DeformacaoRef_ue = polyval(coef, features.ForcaMedia_N);
features.Residuo_ue = features.DeformacaoMedia_ue - features.DeformacaoRef_ue;

fprintf('Janelas lidas de %s\n', nomeJanelas);
fprintf('Reta de referência: %.3f µε/N de declive e %.3f µε na origem.\n', coef(1), coef(2));
linhasTreino = find(~emTeste);
disp(features(linhasTreino(1:min(9, numel(linhasTreino))), :));

%% 4. Comparar as características visualmente antes do teste
% Usa só os ensaios de treino para explorar as características. Os rótulos
% dos ensaios de teste serão retomados depois de prever no Exemplo 3.
emTreino = ~emTeste;
refTreino = emTreino & eReferencia;
finaTreino = emTreino & features.Condicao == "espessura_reduzida";
corRef = [0.16 0.36 0.63];
corFina = [0.80 0.32 0.12];

figure('Name', 'AET | Características de treino', 'Color', 'w');
subplot(2, 2, [1 2]);
hold on
scatter(features.ForcaMedia_N(refTreino), features.DeformacaoMedia_ue(refTreino), ...
    38, corRef, 'filled');
scatter(features.ForcaMedia_N(finaTreino), features.DeformacaoMedia_ue(finaTreino), ...
    38, corFina, 'filled');
forcaAjuste = [min(features.ForcaMedia_N(refTreino)), max(features.ForcaMedia_N(refTreino))];
plot(forcaAjuste, polyval(coef, forcaAjuste), 'k--', 'LineWidth', 1.3);
xlabel('Força média (N)');
ylabel('Deformação média (µε)');
title('Um ponto por patamar de treino');
legend('Referência', 'Espessura reduzida', 'Reta de referência', 'Location', 'best');
grid on

subplot(2, 2, 3);
compararCaracteristica(features.DeformacaoMedia_ue, refTreino, finaTreino, corRef, corFina);
ylabel('Deformação média (µε)');
title('Deformação medida');

subplot(2, 2, 4);
compararCaracteristica(features.Residuo_ue, refTreino, finaTreino, corRef, corFina);
yline(0, 'k:');
ylabel('Resíduo (µε)');
title('Desvio face à referência à mesma força');

%% 5. Exportar para o Exemplo 3
% Cada linha representa um patamar. O CSV também identifica o ensaio, o
% conjunto e a condição. A condição é a saída a prever no Exemplo 3.
if guardarCSV
    destino = fullfile(pasta, 'features_viga.csv');
    writetable(features, destino);
    fprintf('Foram gravados %d patamares em %s\n', height(features), destino);
end

function compararCaracteristica(valores, refTreino, finaTreino, corRef, corFina)
    % Um pequeno afastamento horizontal ajuda a ver pontos sobrepostos.
    posRef = 1 + linspace(-0.10, 0.10, nnz(refTreino))';
    posFina = 2 + linspace(-0.10, 0.10, nnz(finaTreino))';
    hold on
    scatter(posRef, valores(refTreino), 30, corRef, 'filled');
    scatter(posFina, valores(finaTreino), 30, corFina, 'filled');
    xticks([1 2]);
    xticklabels({'Referência', 'Espessura reduzida'});
    xlim([0.65 2.35]);
    grid on
end
