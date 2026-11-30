# Lig 4 Online

Projeto final de Programação Mobile: jogo multiplayer em Flutter com Firebase (Firestore + Crashlytics).

**Integrantes:** Benjamin Suzuki, Felipe de Freitas, Lucas Mesquita e Ryan Cavalcanti.

## O jogo

Lig 4 (Connect Four) para dois jogadores em aparelhos diferentes.

1. Um jogador cria a sala e recebe um código de 4 caracteres.
2. O outro digita o código e entra. A partida começa na hora.
3. Na sua vez, o jogador toca numa coluna e a peça cai até a posição livre mais baixa.
4. Vence quem alinhar 4 peças da sua cor na horizontal, vertical ou diagonal.
5. Tabuleiro cheio (42 peças) sem 4 alinhadas: empate.
6. Sair no meio da partida conta como desistência e o outro vence.
7. No fim, os dois podem pedir revanche. Quem começa alterna a cada partida.

## Tecnologia

* Flutter (Dart), app Android
* Cloud Firestore: estado da partida compartilhado em tempo real
* Firebase Crashlytics: monitoramento de crashes e erros não fatais
* shared_preferences: guarda o apelido e um ID aleatório do aparelho

Tudo no plano gratuito (Spark) do Firebase.

## Arquitetura de comunicação

Não existe backend próprio. Cada sala é um documento `rooms/{CODIGO}` no Firestore com o tabuleiro (lista de 42 números), de quem é a vez, os dois jogadores, o vencedor e a linha vencedora.

* **Leitura:** os dois aparelhos escutam o mesmo documento com `snapshots()`. Qualquer mudança chega aos dois em tempo real.
* **Escrita:** toda jogada é feita numa **transação** do Firestore. Dentro dela o app relê a sala, confere se é mesmo a vez daquele jogador e se a coluna tem espaço, aplica a jogada, verifica vitória e grava. Se os dois aparelhos escreverem ao mesmo tempo, o Firestore refaz uma das transações com o dado novo. Por isso o estado nunca diverge.
* **Regras de segurança** (`firestore.rules`): só permitem a coleção `rooms`, exigem tabuleiro de 42 casas e status válido.

Arquivos principais:

| Arquivo | Função |
|---|---|
| `lib/game/lig4_logic.dart` | Regras puras: queda da peça, vitória, empate |
| `lib/game/room.dart` | Modelo da sala (espelho do documento) |
| `lib/services/room_service.dart` | Criar, entrar, jogar, revanche e sair (transações) |
| `lib/services/monitoring.dart` | Tudo do Crashlytics |
| `lib/screens/home_screen.dart` | Apelido, criar sala, entrar por código |
| `lib/screens/game_screen.dart` | Sala de espera, tabuleiro e resultado |
| `lib/screens/diagnostics_screen.dart` | Botões de teste do Crashlytics |
| `test/lig4_logic_test.dart` | Testes das regras do jogo |

## Crashlytics no app

* `FlutterError.onError` e `PlatformDispatcher.instance.onError` mandam qualquer erro não tratado como **crash**.
* Falhas de rede ao criar sala, entrar ou jogar viram **erro não fatal** (`recordError`) com um motivo legível.
* Ações do jogador viram **logs** (`sala criada`, `jogada: jogador 1 coluna 4`) e aparecem na aba Registros do relatório.
* Chaves personalizadas `room_code` e `player_number`, e o ID aleatório do aparelho como identificador (nenhum dado pessoal).
* Tela de testes (ícone de inseto na tela inicial): registrar erro não fatal e forçar crash.

**Crash x erro não fatal x evento de uso**

* **Crash:** falha que fecha o app. O relatório é salvo e enviado na próxima abertura.
* **Erro não fatal:** exceção capturada; o app continua, mas o erro vai para o console com stack trace.
* **Evento de uso:** registro de algo que o usuário fez, sem erro. No Crashlytics entra como log dentro do relatório, para reconstruir o caminho até o problema. (Contagem de eventos para estatística é papel do Google Analytics, não do Crashlytics.)

**Dados que o Crashlytics mostra:** tipo e mensagem da exceção, stack trace, data e hora, versão do app, modelo do aparelho, versão do Android, memória e espaço livres, se o app estava em primeiro plano, logs, chaves personalizadas e quantos usuários foram afetados.

# Passo a passo para rodar

## 1. Pré-requisitos (uma pessoa do grupo basta)

* Flutter instalado (`flutter doctor` sem erro na parte de Android)
* Node.js, para o Firebase CLI
* Uma conta Google
* Dois celulares Android com depuração USB ligada, ou um celular e um emulador

## 2. Montar o projeto

No Linux ou macOS:

```bash
bash setup.sh ~/lig4_online_app
```

O script cria o projeto Flutter, copia o código, adiciona os pacotes, ajusta o Android (minSdk 23 e permissão de internet) e roda os testes.

No Windows (terminal PowerShell do VS Code, dentro da pasta `lig4_online`):

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1 C:\projetos\lig4_online_app
```

Ou faça o mesmo à mão:

```bash
flutter create --org br.edu.cesupa --project-name lig4_online --platforms android lig4_online_app
```

Copie as pastas `lib` e `test` deste pacote por cima das do projeto (apague `test/widget_test.dart`), depois dentro da pasta:

```bash
flutter pub add firebase_core cloud_firestore firebase_crashlytics shared_preferences
```

Em `android/app/build.gradle.kts` troque `minSdk = flutter.minSdkVersion` por `minSdk = 23`. Em `android/app/src/main/AndroidManifest.xml`, logo abaixo da linha `<manifest ...>`, adicione `<uses-permission android:name="android.permission.INTERNET"/>`.

## 3. Criar o projeto no Firebase

1. Acesse https://console.firebase.google.com e clique em **Criar projeto** (pode desligar o Google Analytics).
2. Menu **Criação > Firestore Database > Criar banco de dados**. Local: `southamerica-east1 (São Paulo)`. Modo: produção.
3. Aba **Regras**: apague tudo, cole o conteúdo de `firestore.rules` e clique em **Publicar**.
4. Menu **Executar > Crashlytics**. Se aparecer o botão para ativar, ative. (Às vezes ele só fica ativo depois do primeiro relatório.)

## 4. Ligar o app ao Firebase

Dentro da pasta do projeto:

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```

No `flutterfire configure`, escolha o projeto criado e marque só **android**. Ele gera `lib/firebase_options.dart` e `android/app/google-services.json` e registra os plugins do Gradle.

Se o comando `flutterfire` não for encontrado, adicione `~/.pub-cache/bin` ao PATH:

```bash
export PATH="$PATH:$HOME/.pub-cache/bin"
```

Confira se o arquivo `android/settings.gradle.kts` tem a linha do plugin `com.google.firebase.crashlytics`. Se não tiver, rode `flutterfire configure` de novo (os pacotes precisam estar adicionados antes).

## 5. Rodar e gerar o APK

```bash
flutter run                  # com o celular plugado
flutter build apk --release  # gera build/app/outputs/flutter-apk/app-release.apk
```

Mande o APK para o segundo celular (Drive, WhatsApp ou cabo) e instale permitindo fontes desconhecidas.

## 6. Testar o Crashlytics (fazer até quarta, os relatórios podem demorar)

1. Abra o app, toque no ícone de inseto e em **Registrar erro não fatal**.
2. Toque em **Forçar crash de teste**. O app fecha. **Abra o app de novo** para o relatório ser enviado.
3. Espere alguns minutos e veja no console em **Crashlytics**. Clique na ocorrência para ver stack trace, versão, aparelho, logs e chaves.
4. Tire print do console funcionando como garantia, caso a internet do laboratório falhe na hora.

# Roteiro da apresentação

1. **Conceito e tecnologia (1 min):** Lig 4 multiplayer em Flutter, estado no Firestore, monitoramento no Crashlytics. Mostrar as regras na tela inicial.
2. **Conectar dois jogadores (1 min):** celular A cria a sala e mostra o código; celular B digita e entra.
3. **Partida completa (2 a 3 min):** jogar até alguém alinhar 4. Mostrar a troca de vez, a peça aparecendo no outro aparelho e a linha vencedora destacada. Se der tempo, mostrar a revanche.
4. **Crashlytics (2 min):** tela de testes, registrar erro não fatal, abrir o console e mostrar a ocorrência (tipo, horário, versão, stack trace, logs da partida, chave `room_code`).
5. **Explicação (1 min):** como a transação garante o estado consistente e como o Crashlytics ajuda a achar e priorizar erros depois que o app está nas mãos dos usuários.

Dica: abram o console do Firestore em **Dados** durante a partida. O documento da sala muda a cada jogada e isso ajuda muito a explicar o multiplayer.

# Problemas comuns

* **`firebase_options.dart` não encontrado:** faltou rodar `flutterfire configure`.
* **Erro de minSdk ao compilar:** confira o passo do `minSdk = 23`.
* **Permission denied no Firestore:** as regras não foram publicadas (passo 3.3).
* **Crash não aparece no console:** abra o app de novo depois do crash, confira a internet e espere alguns minutos.
* **App fica carregando para sempre:** celular sem internet, ou `google-services.json` de outro projeto.
