# Padrões de complexidade desnecessária

Lista usada pelos dois modos da `simplificar`. Toda abstração precisa justificar a existência com um
benefício **real e atual**, não com um uso futuro hipotético.

Para cada achado, registre: **o quê**, **onde** (arquivo e linhas) e **por que importa** (o custo
real para quem mantém, depura ou chega no código).

## O que é

### Abstração prematura

- Interface, classe abstrata ou protocolo com **uma** implementação.
- Padrão de projeto (Factory, Strategy, Observer, Mediator) onde um `if` resolveria.
- Camada de passagem: função ou classe que recebe e repassa sem acrescentar lógica.
- Herança com 3 ou mais níveis onde composição seria mais simples; classe base com um só filho.
- Tipo genérico num contexto em que o tipo nunca varia.
- Evento ou pub-sub entre dois componentes do mesmo processo.

### Excesso de engenharia na estrutura

- Pasta com um único arquivo.
- Separação excessiva para uma funcionalidade simples (controller + service + repository + DTO +
  mapper + validator para um CRUD).
- Arquivo barrel/index que só reexporta.
- Vários arquivos de configuração que caberiam num.

### Dependências inchadas

- Biblioteca pesada para uma função trivial.
- Duas bibliotecas que fazem a mesma coisa.
- Biblioteca substituível por recurso nativo da linguagem.
- Wrapper próprio em volta de uma biblioteca de API já simples.
- Dependência instalada e nunca importada.

### Código complexo

- Função com mais de 50 linhas ou mais de 4 parâmetros.
- Aninhamento com mais de 3 níveis; condição que pode ser achatada com retorno antecipado.
- Estado global ou singleton sem necessidade.
- Tratamento de erro excessivamente defensivo para um cenário que não acontece.
- Duplicação: o mesmo trecho em dois lugares.
- Função auxiliar usada uma única vez, que só esconde três linhas óbvias.
- Número ou texto mágico sem nome.
- Comentário que explica "o quê" em vez de "por quê".

### Código morto

- Função, arquivo, export, rota ou parâmetro nunca referenciado.
- Ramo de código inalcançável; flag que nunca muda.

### Configuração e infraestrutura (só modo projeto)

- Muitas variáveis de ambiente para rodar localmente.
- Docker, CI ou build com etapas desnecessárias.
- Regras de lint ou formatação configuradas além do necessário.

### Testes

- Mock em excesso, que torna o teste frágil.
- Teste de detalhe de implementação em vez de comportamento.
- Fixture mais complexa que o código testado; utilitário de teste duplicado.

## O que não é

Não aponte, e marque como **justificado** no relatório quando vier ao caso:

- Abstração usada por vários consumidores reais.
- Separação exigida pelo framework ou pela plataforma.
- Tratamento de erro para um cenário real de produção.
- Tipagem que pega bug real.
- Teste que valida comportamento real.
- Configuração que existe para um cenário real de implantação.
- Padrão que o `CLAUDE.md` do projeto declara como convenção — aponte só se a convenção em si for
  o problema, e nesse caso como achado de projeto, não da change.
