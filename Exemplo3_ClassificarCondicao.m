%% AET | Exemplo 3 — Classificar a condição da viga
% Pergunta: qual das duas características permite distinguir melhor as
% condições da viga num ensaio novo?
%
% 1. Antes de correr, prevê qual das características dará menos erros.
% 2. Compara os limiares aprendidos e as matrizes de confusão no teste.
% 3. Explica um erro a partir da força, da deformação e do resíduo.
%
% Coloca este script junto de features_viga_referencia.csv. Para usar os
% resultados do teu grupo, coloca aí features_viga.csv e altera a opção
% abaixo. A árvore de uma divisão é implementada em MATLAB base.

%% 1. Ler a tabela e recuperar a separação por ensaio
pasta = fileparts(mfilename('fullpath'));
usarFeaturesDoGrupo = false;

nomeCSV = 'features_viga_referencia.csv';
if usarFeaturesDoGrupo
    nomeCSV = 'features_viga.csv';
end
ficheiro = fullfile(pasta, nomeCSV);
assert(isfile(ficheiro), 'Falta %s na pasta do script.', nomeCSV);
dados = readtable(ficheiro);

conjunto = string(dados.Conjunto);
emTreino = conjunto == "treino";
emTeste = conjunto == "teste";
assert(all(emTreino | emTeste) && any(emTreino) && any(emTeste), ...
    'O CSV deve identificar os patamares de treino e de teste.');
ids = string(dados.EnsaioID);
assert(isempty(intersect(ids(emTreino), ids(emTeste))), ...
    'Foi encontrado um ensaio com patamares no treino e no teste.');

% A classe 1 representa a condição de referência e a classe 2 representa a
% viga com espessura reduzida. A classe é conhecida nestes dados simulados.
condicao = string(dados.Condicao);
nomesClasses = ["referencia", "espessura_reduzida"];
rotulos = ["Referência", "Espessura reduzida"];
[classeValida, classe] = ismember(condicao, nomesClasses);
assert(all(classeValida) && numel(unique(classe(emTreino))) == 2 && ...
    numel(unique(classe(emTeste))) == 2, ...
    'As duas condições devem estar presentes no treino e no teste.');

X = [dados.DeformacaoMedia_ue, dados.Residuo_ue];
assert(all(isfinite(X(:))), 'Há valores inválidos nas características.');
nomesModelos = ["Deformação média"; "Resíduo carga–deformação"];
classeTeste = classe(emTeste);
fprintf('Treino: %d ensaios, %d patamares. Teste: %d ensaios, %d patamares.\n', ...
    numel(unique(ids(emTreino))), nnz(emTreino), ...
    numel(unique(ids(emTeste))), nnz(emTeste));

%% 2. Treinar duas árvores com a mesma complexidade
% Cada árvore aprende um limiar para uma só característica. A função no
% fim do script avalia os limiares entre valores consecutivos de treino.
% Depois de escolher a divisão, cada ramo prevê a sua classe maioritária.
nModelos = size(X, 2);
limiares = zeros(nModelos, 1);
classesRamos = zeros(nModelos, 2);
previsoes = zeros(nnz(emTeste), nModelos);

for j = 1:nModelos
    [limiares(j), classesRamos(j,:)] = treinarArvoreUmaDivisao(X(emTreino,j), classe(emTreino));

    % Aplicar ao teste a regra aprendida no treino.
    ramoDireito = X(emTeste,j) > limiares(j);
    previsoes(~ramoDireito,j) = classesRamos(j,1);
    previsoes(ramoDireito,j) = classesRamos(j,2);
    fprintf('%s | até %.2f µε: %s | acima: %s\n', ...
        char(nomesModelos(j)), limiares(j), ...
        char(rotulos(classesRamos(j,1))), char(rotulos(classesRamos(j,2))));
end

%% 3. Comparar as matrizes de confusão no mesmo teste
% Linhas: classes reais. Colunas: classes previstas. A diagonal representa
% os acertos. O recall é a fração de patamares de uma classe identificados.
fig = figure('Name', 'AET | Classificação dos mesmos patamares de teste', 'Color', 'w');
exatidao = zeros(nModelos, 1);
recall = zeros(nModelos, 2);
for j = 1:nModelos
    matriz = accumarray([classeTeste, previsoes(:,j)], 1, [2 2]);
    exatidao(j) = trace(matriz) / sum(matriz(:));
    recall(j,:) = (diag(matriz) ./ sum(matriz, 2))';

    ax = subplot(1, 2, j, 'Parent', fig);
    imagesc(ax, matriz, [0, max(sum(matriz, 2))]);
    axis(ax, 'image');
    ax.XTick = 1:2;
    ax.YTick = 1:2;
    ax.XTickLabel = cellstr(rotulos);
    ax.YTickLabel = cellstr(rotulos);
    xlabel(ax, 'Condição prevista');
    ylabel(ax, 'Condição real');
    title(ax, sprintf('%s | %.1f%% de acertos', char(nomesModelos(j)), 100 * exatidao(j)));
    for linha = 1:2
        for coluna = 1:2
            text(ax, coluna, linha, num2str(matriz(linha,coluna)), ...
                'HorizontalAlignment', 'center', 'FontSize', 14, ...
                'FontWeight', 'bold', 'Color', [0.08 0.16 0.24]);
        end
    end
end
colormap(fig, [linspace(0.97,0.37,64)', linspace(0.98,0.71,64)', linspace(1.0,0.89,64)']);
metricas = table(nomesModelos, 100 * exatidao, 100 * recall(:,1), 100 * recall(:,2), ...
    'VariableNames', {'Modelo','Exatidao_pct','RecallReferencia_pct','RecallEspessuraReduzida_pct'});
disp(metricas);

%% 4. Interpretar uma previsão à luz das medições
% Dá prioridade a um caso em que o resíduo corrige o erro da deformação.
caso = find(previsoes(:,1) ~= classeTeste & previsoes(:,2) == classeTeste, 1);
if isempty(caso)
    caso = find(any(previsoes ~= classeTeste, 2), 1);
end
if isempty(caso)
    caso = 1;
end
teste = dados(emTeste,:);
fprintf('\nCaso para discussão | Ensaio %s, patamar %d\n', ...
    char(string(teste.EnsaioID(caso,:))), teste.Patamar(caso));
fprintf('Força média: %.2f N | Deformação média: %.2f µε\n', ...
    teste.ForcaMedia_N(caso), teste.DeformacaoMedia_ue(caso));
fprintf('Deformação esperada na referência: %.2f µε | Resíduo: %+.2f µε\n', ...
    teste.DeformacaoRef_ue(caso), teste.Residuo_ue(caso));
fprintf('Real: %s | Árvore da deformação: %s | Árvore do resíduo: %s\n', ...
    char(rotulos(classeTeste(caso))), char(rotulos(previsoes(caso,1))), ...
    char(rotulos(previsoes(caso,2))));
% Que papel teve a força na interpretação da deformação medida?
% Cada patamar recebeu uma previsão. Vários patamares vêm do mesmo ensaio.
% Que ensaios adicionais permitiriam avaliar a aplicação a outras vigas?

function [limiar, classesRamos] = treinarArvoreUmaDivisao(x, y)
    valores = unique(x);
    assert(numel(valores) >= 2, ...
        'Uma árvore de uma divisão precisa de dois valores de treino distintos.');
    candidatos = valores(1:end-1) + diff(valores) / 2;
    impureza = zeros(size(candidatos));
    for k = 1:numel(candidatos)
        esquerda = x <= candidatos(k);
        % Contagem de cada classe nos dois ramos.
        contagens = [nnz(esquerda & y == 1), nnz(esquerda & y == 2); ...
                     nnz(~esquerda & y == 1), nnz(~esquerda & y == 2)];
        nRamo = sum(contagens, 2);
        proporcoes = contagens ./ nRamo;
        giniRamo = 1 - sum(proporcoes.^2, 2);
        impureza(k) = sum(nRamo .* giniRamo) / numel(y);
    end
    % Em caso de empate, fica o primeiro limiar, por ordem crescente.
    [~, melhor] = min(impureza);
    limiar = candidatos(melhor);
    esquerda = x <= limiar;
    classesRamos = [mode(y(esquerda)), mode(y(~esquerda))];
end
