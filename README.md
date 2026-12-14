# Peripheral Battery

Veja a bateria do teclado e do mouse na barra de menus do macOS. O app usa Swift e AppKit, atualiza as leituras a cada 60 segundos e ao despertar do Mac. Para consultar na hora, clique no ícone e escolha **Atualizar agora**.

## Dispositivos testados

| Dispositivo | Conexão | Leitura |
| --- | --- | --- |
| Keychron K17 Max | Bluetooth Low Energy | Porcentagem, mesmo sem o receptor USB |
| Logitech G PRO X Superlight 2 | Receptor LIGHTSPEED `046D:C547` | Porcentagem e estado de carregamento |

O K17 Max funciona por Bluetooth com o firmware original. O app usa a leitura de acessórios do macOS. Para o mouse, consulta o recurso [Unified Battery do HID++](https://github.com/torvalds/linux/blob/master/drivers/hid/hid-logitech-hidpp.c).

## Compilar e abrir

Use macOS 13 ou posterior com as ferramentas de linha de comando do Xcode. Se necessário, instale-as com `xcode-select --install`. O app dispensa pacotes externos.

```sh
git clone https://github.com/yuuzhou5/peripheral-battery.git
cd peripheral-battery
zsh build.sh
open "build/Peripheral Battery.app"
```

Para manter o app instalado, copie **Peripheral Battery.app** de `build` para `~/Applications`. Para abri-lo ao iniciar a sessão, adicione essa cópia em **Ajustes do Sistema → Geral → Itens de Início**.

## Diagnóstico

Execute os comandos na raiz do projeto após compilar.

```sh
app="build/Peripheral Battery.app/Contents/MacOS/PeripheralBattery"
"$app" --check      # Mostra as leituras atuais
"$app" --self-test  # Testa os decodificadores sem exigir periféricos
"$app" --probe      # Consulta as interfaces dos dispositivos
```

- **Teclado ausente** — acorde o teclado, confirme a conexão Bluetooth e execute `pmset -g accps`. Procure a linha de `Keychron K17 Max` com a porcentagem. Sem leitura válida, o app oculta o teclado.
- **Mouse com um traço** — mova o mouse e escolha **Atualizar agora**. Quando a consulta falha, o app descarta o valor anterior.

O app faz as consultas localmente. Não captura teclas, altera configurações dos periféricos nem instala firmware.
