extends Control

## Tela de Política de Privacidade

@onready var background: TextureRect = %Background
@onready var close_btn: Button = %CloseBtn
@onready var content: RichTextLabel = %Content
@onready var accept_btn: Button = %AcceptBtn
@onready var decline_btn: Button = %DeclineBtn

var _privacy_text: String = """
[center][b][color=#FFD700]POLÍTICA DE PRIVACIDADE - ETERNAL LEGENDS[/color][/b][/center]

[color=#FFD700][b]1. INFORMAÇÕES COLETADAS[/b][/color]

[b]Dados de Conta:[/b]
[ul]
[li]E-mail (para login e recuperação)[/li]
[li]ID do Jogador (se criado via Player ID)[/li]
[li]Senha (armazenada apenas como hash seguro pelo Firebase)[/li]
[li]Token de autenticação Google (se login via Google)[/li]
[/ul]

[b]Dados de Jogo:[/b]
[ul]
[li]Progresso: nível, experiência, missões, conquistas[/li]
[li]Inventário: itens, equipamentos, moedas[/li]
[li]Estatísticas: tempo de jogo, mortes, vitórias[/li]
[li]Preferências: configurações de vídeo, áudio, controles[/li]
[/ul]

[b]Dados Técnicos:[/b]
[ul]
[li]Endereço IP (para segurança e geolocalização aproximada)[/li]
[li]Modelo do dispositivo, SO, versão do app[/li]
[li]Logs de erro e falhas (crash reports)[/li]
[li]Identificadores de publicidade (se consentido)[/li]
[/ul]

[color=#FFD700][b]2. COMO USAMOS SEUS DADOS[/b][/color]
[ul]
[li]Autenticação e segurança da conta[/li]
[li]Sincronização de progresso entre dispositivos[/li]
[li]Melhoria do jogo (balanceamento, correção de bugs)[/li]
[li]Comunicações: atualizações, eventos, suporte[/li]
[li]Prevenção de fraude e trapaça[/li]
[li]Análise de uso agregada (anonimizada)[/li]
[/ul]

[color=#FFD700][b]3. COMPARTILHAMENTO DE DADOS[/b][/color]
NÃO vendemos seus dados pessoais.
Compartilhamos apenas com:
[ul]
[li]Firebase/Google (autenticação, banco de dados, analytics)[/li]
[li]Google Play Services (conquistas, leaderboards, compras)[/li]
[li]Provedores de nuvem (hospedagem de servidores)[/li]
[li]Autoridades legais (quando exigido por lei)[/li]
[/ul]
Todos os parceiros têm acordos de proteção de dados (DPA).

[color=#FFD700][b]4. ARMAZENAMENTO E SEGURANÇA[/b][/color]
[ul]
[li]Dados criptografados em trânsito (TLS 1.2+) e em repouso (AES-256)[/li]
[li]Senhas NUNCA armazenadas em texto puro (hash bcrypt/scrypt via Firebase)[/li]
[li]Tokens de sessão com expiração e rotação automática[/li]
[li]Acesso restrito: apenas equipe autorizada[/li]
[li]Auditorias de segurança regulares[/li]
[/ul]

[color=#FFD700][b]5. SEUS DIREITOS (LGPD/GDPR)[/b][/color]
Você pode solicitar a qualquer momento:
[ul]
[li]Acesso aos seus dados[/li]
[li]Correção de dados incorretos[/li]
[li]Exclusão da conta e dados (direito ao esquecimento)[/li]
[li]Portabilidade dos dados[/li]
[li]Restrição ou oposição ao processamento[/li]
[li]Retirada de consentimento (marketing, analytics)[/li]
[/ul]
Contato: privacy@eternallegends.com

[color=#FFD700][b]6. RETENÇÃO DE DADOS[/b][/color]
[ul]
[li]Dados de conta: enquanto a conta estiver ativa[/li]
[li]Após exclusão: 30 dias para recuperação, depois anonimização[/li]
[li]Logs técnicos: 90 dias[/li]
[li]Dados de compras: 5 anos (obrigatório fiscal)[/li]
[/ul]

[color=#FFD700][b]7. CRIANÇAS E ADOLESCENTES[/b][/color]
Idade mínima: 13 anos. Não coletamos intencionalmente dados de menores de 13. Se descobrir, excluiremos imediatamente.

[color=#FFD700][b]8. TRANSFERÊNCIA INTERNACIONAL[/b][/color]
Servidores podem estar em outros países. Garantimos proteção adequada (Standard Contractual Clauses, adequação LGPD).

[color=#FFD700][b]9. ALTERAÇÕES NESTA POLÍTICA[/b][/color]
Notificaremos no jogo sobre mudanças materiais. Versão anterior arquivada.

[color=#FFD700][b]10. CONTATO[/b][/color]
Encarregado de Dados (DPO): dpo@eternallegends.com
Suporte geral: support@eternallegends.com

[center][i]Última atualização: 28 de novembro de 2026 | Versão 1.0[/i][/center]
"""

func _ready() -> void:
	close_btn.pressed.connect(_on_close)
	accept_btn.pressed.connect(_on_accept)
	decline_btn.pressed.connect(_on_decline)

	content.text = _privacy_text
	content.scroll_following = true

	content.gui_input.connect(_on_content_input)

func _on_content_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_check_scroll_bottom()
	elif event is InputEventKey and event.pressed and event.keycode in [
		KEY_DOWN,
		KEY_PAGEDOWN,
		KEY_END
	]:
		_check_scroll_bottom()

func _check_scroll_bottom() -> void:
	await get_tree().process_frame

	var v_scroll := content.get_v_scroll_bar()
	if v_scroll and v_scroll.value >= v_scroll.max_value - 10:
		accept_btn.disabled = false

func _on_close() -> void:
	UIManager.change_scene("res://scenes/login.tscn")

func _on_accept() -> void:
	var config := ConfigFile.new()
	config.load("user://game_settings.cfg")
	config.set_value("legal", "privacy_accepted", true)
	config.set_value("legal", "privacy_version", "1.0")
	config.set_value(
		"legal",
		"privacy_date",
		Time.get_datetime_string_from_system()
	)
	config.save("user://game_settings.cfg")

	UIManager.show_notification.emit(
		"Política de Privacidade aceita!",
		"success"
	)
	_on_close()

func _on_decline() -> void:
	UIManager.show_confirmation.emit(
		"Confirmar Recusa",
		"Ao não aceitar a Política de Privacidade, você não poderá criar uma conta. Tem certeza?",
		Callable(self, "_on_decline_confirmed"),
		Callable(self, "_on_decline_cancelled")
	)

func _on_decline_confirmed() -> void:
	UIManager.change_scene("res://scenes/login.tscn")

func _on_decline_cancelled() -> void:
	pass