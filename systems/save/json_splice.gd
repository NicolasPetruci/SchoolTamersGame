extends RefCounted
## Troca o valor de uma chave num texto JSON sem reescrever o resto (Story 8.6).
## Reler e regravar pelo JSON do Godot mudaria o arquivo todo: os inteiros voltam
## float ("3" viraria "3.0") e a precisão dos decimais se perde. Só vale para
## texto que o JSON.parse já aceitou.


## O texto com o valor de `path` (chaves de objetos aninhados) trocado por
## `value`, já em JSON. A última chave é criada se faltar. "" se o caminho não
## passa por objetos.
static func set_value(text: String, path: Array[String], value: String) -> String:
	var start := _skip_blank(text, 0)
	for depth in path.size():
		if start >= text.length() or text[start] != "{":
			return ""
		var member := _find(text, start, path[depth])
		var last := depth == path.size() - 1
		if member.start < 0:
			if not last:
				return ""
			var added := "%s: %s" % [JSON.stringify(path[depth]), value]
			if member.after >= 0:
				return text.left(member.after) + ", " + added + text.substr(member.after)
			return text.left(start + 1) + added + text.substr(start + 1)
		if last:
			return text.left(member.start) + value + text.substr(member.end)
		start = member.start
	return ""


## {start, end} do valor de `key` no objeto que abre em `open` (start -1 se não
## há) e `after`, o fim do último valor do objeto (-1 se vazio). Chave repetida:
## vale a última, como no JSON.parse.
static func _find(text: String, open: int, key: String) -> Dictionary:
	var found := {"start": -1, "end": -1, "after": -1}
	var i := _skip_blank(text, open + 1)
	while i < text.length() and text[i] == "\"":
		var name_end := _skip_string(text, i)
		var name: Variant = JSON.parse_string(text.substr(i, name_end - i))
		## Depois do nome vem o ":".
		var start := _skip_blank(text, _skip_blank(text, name_end) + 1)
		var end := _skip_value(text, start)
		if name is String and name == key:
			found.start = start
			found.end = end
		found.after = end
		i = _skip_blank(text, end)
		if i < text.length() and text[i] == ",":
			i = _skip_blank(text, i + 1)
	return found


static func _skip_blank(text: String, i: int) -> int:
	while i < text.length() and text[i] in [" ", "\t", "\n", "\r"]:
		i += 1
	return i


## O índice depois da aspa que fecha o texto que abre em `i`.
static func _skip_string(text: String, i: int) -> int:
	i += 1
	while i < text.length() and text[i] != "\"":
		i += 2 if text[i] == "\\" else 1
	return i + 1


## O índice depois do valor que começa em `i`.
static func _skip_value(text: String, i: int) -> int:
	if i >= text.length():
		return i
	if text[i] == "\"":
		return _skip_string(text, i)
	if text[i] == "{" or text[i] == "[":
		var depth := 0
		while i < text.length():
			if text[i] == "\"":
				i = _skip_string(text, i)
				continue
			if text[i] == "{" or text[i] == "[":
				depth += 1
			elif text[i] == "}" or text[i] == "]":
				depth -= 1
				if depth == 0:
					return i + 1
			i += 1
		return i
	while i < text.length() and not text[i] in [",", "}", "]", " ", "\t", "\n", "\r"]:
		i += 1
	return i
