extends Control

## Tela de Termos de Serviço

@onready var background: TextureRect = %Background
@onready var close_btn: TextureButton = %CloseBtn
@onready var content: RichTextLabel = %Content
@onready var accept_btn: Button = %AcceptBtn
@onready var decline_btn: Button = %DeclineBtn

var _terms_text: String = """
[center][b][color=#FFD700]TERMOS DE SERVIÇO - ETERNAL LEGENDS[/color][/b][/center]

[color=#FFD700][b]1. ACEITAÇÃO DOS TERMOS[/b][/color]
Ao acessar e jogar Eternal Legends, você concorda em cumprir estes Termos de Serviço. Se não concordar com qualquer parte, não utilize o jogo.

[color=#FFD700][b]2. DESCRIÇÃO DO SERVIÇO[/b][/color]
Eternal Legends é um MMORPG 3D de fantasia medieval gratuito para jogar, com compras opcionais dentro do aplicativo. O serviço inclui acesso aos servidores, atualizações de conteúdo, suporte ao jogador e recursos de comunidade.

[color=#FFD700][b]3. CONTA DO JOGADOR[/b][/color]
[ul]
[li]Você é responsável por manter a confidencialidade de suas credenciais de login.[/li]
[li]Não compartilhe sua conta com terceiros.[/li]
[li]Você deve ter pelo menos 13 anos para criar uma conta.[/li]
[li]Uma pessoa = uma conta principal. Contas alternativas são permitidas mas não para vantagem indevida.[/li]
[/ul]

[color=#FFD700][b]4. CONDUTA DO JOGADOR[/b][/color]
É proibido:
[ul]
[li]Uso de cheats, hacks, bots, exploits ou software de terceiros não autorizado.[/li]
[li]Assédio, bullying, discurso de ódio, ameaças ou comportamento tóxico.[/li]
[li]Comércio de contas, moeda virtual ou itens por dinheiro real (RMT).[/li]
[li]Spam, publicidade não solicitada ou divulgação de informações pessoais de outros.[/li]
[li]Tentativa de acesso não autorizado a sistemas, servidores ou dados de outros jogadores.[/li]
[li]Uso de nomes ofensivos, impróprios ou que violem marcas registradas.[/li]
[/ul]
Violações podem resultar em suspensão temporária ou banimento permanente.

[color=#FFD700][b]5. COMPRAS NO JOGO[/b][/color]
[ul]
[li]Compras são opcionais e não necessárias para progredir.[/li]
[li]Todos os preços incluem impostos aplicáveis.[/li]
[li]Reembolsos seguem a política da loja (Google Play).[/li]
[li]Itens comprados são licenças de uso, não propriedade.[/li]
[li]Podemos alterar preços e ofertas a qualquer momento.[/li]
[/ul]

[color=#FFD700][b]6. PROPRIEDADE INTELECTUAL[/b][/color]
Todo conteúdo do jogo (arte, código, música, lore, personagens) é propriedade dos desenvolvedores. É concedida licença limitada, não exclusiva e revogável para uso pessoal e não comercial.

[color=#FFD700][b]7. DISPONIBILIDADE DO SERVIÇO[/b][/color]
[ul]
[li]Nos esforçamos para manter o jogo disponível 24/7.[/li]
[li]Manutenções programadas serão anunciadas com antecedência.[/li]
[li]Interrupções não planejadas podem ocorrer.[/li]
[li]Podemos descontinuar o serviço com aviso prévio de 30 dias.[/li]
[/ul]

[color=#FFD700][b]8. LIMITAÇÃO DE RESPONSABILIDADE[/b][/color]
O jogo é fornecido "como está". Não garantimos jogabilidade ininterrupta ou livre de erros. Não nos responsabilizamos por danos indiretos, incidentais ou consequenciais.

[color=#FFD700][b]9. ALTERAÇÕES NOS TERMOS[/b][/color]
Podemos atualizar estes termos. Mudanças significativas serão notificadas no jogo. O uso contínuo após alterações constitui aceitação.

[color=#FFD700][b]10. LEI APLICÁVEL E FORO[/b][/color]
Estes termos são regidos pelas leis do Brasil. Disputas serão resolvidas no foro da comarca de São Paulo/SP.

[color=#FFD700][b]11. CONTATO[/b][/color]
Dúvidas sobre estes termos: support@eternallegends.com

[center][i]Última atualização: 28 de novembro de 2026[/i][/center]
"""

func _ready() -> void:
	close_btn.pressed.connect(_on_close)
	accept_btn.pressed.connect(_on_accept)
	decline_btn.pressed.connect(_on_decline)

	content.text = _terms_text
	content.scroll_following = true

	# Habilitar botão aceitar após rolar até o final
	content.gui_input.connect(_on_content_input)

func _on_content_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_check_scroll_bottom()
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_DOWN, KEY_PAGE_DOWN, KEY_END]:
		_check_scroll_bottom()

func _check_scroll_bottom() -> void:
	await get_tree().process_frame
	var v_scroll = content.get_v_scroll_bar()
	if v_scroll and v_scroll.value >= v_scroll.max_value - 10:
		accept_btn.disabled = false

func _on_close() -> void:
	UIManager.change_scene("res://scenes/login.tscn")

func _on_accept() -> void:
	# Salvar aceite nos settings
	var config = ConfigFile.new()
	config.load("user://game_settings.cfg")
	config.set_value("legal", "terms_accepted", true)
	config.set_value("legal", "terms_version", "1.0")
	config.set_value("legal", "terms_date", Time.get_datetime_string_from_system())
	config.save("user://game_settings.cfg")

	UIManager.show_notification.emit("Termos aceitos!", "success")
	_on_close()

func _on_decline() -> void:
	UIManager.show_confirmation.emit(
		"Confirmar Recusa",
		"Ao não aceitar os Termos, você não poderá criar uma conta ou jogar. Tem certeza?",
		Callable(self, "_on_decline_confirmed"),
		Callable(self, "_on_decline_cancelled")
	)

func _on_decline_confirmed() -> void:
	UIManager.change_scene("res://scenes/login.tscn")

func _on_decline_cancelled() -> void:
	pass