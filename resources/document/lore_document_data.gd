class_name LoreDocumentData
extends Resource
## Um documento de lore (Story 10.6, FR67): só dado. A regra de quando aparece e de
## quem já o tem é do `systems/lore/lore_documents.gd`; a aparência é da tela.
## O bilhete e a carta dos pais (números 1 e 2) não têm texto aqui: ele é o das
## cartas, para nunca existir em dois lugares.

## Aparência do papel. Valor novo sempre no fim.
enum Style { CARTA, LIVRO, DIARIO, ATA, MANUAL, PESQUISA, BILHETE }
## De onde vem: achado num lugar da escola, carta dos pais ou entregue pela história.
enum Source { PLACE, MAIL_FAREWELL, MAIL_MONTHLY, STORY }

@export var id: StringName = &""
## A posição na tabela "Found Documents" (1 a 10): é a ordem da Biblioteca e a
## ordem em que os de um mesmo lugar aparecem.
@export var number: int = 0
@export var style: Style = Style.CARTA
@export var source: Source = Source.PLACE
## Chave de SchoolLayout.PLACES; só nos de `Source.PLACE`.
@export var place: StringName = &""
@export var title_key: String = ""
@export var text_key: String = ""
## A frase que diz o que há no lugar (só onde o lugar ainda está fechado).
@export var offer_key: String = ""
## O texto do botão que pega o documento no lugar.
@export var action_key: String = ""
