class_name Iso
extends RefCounted
## Projeção isométrica 2:1 (research R1 — conversão 2D de 2026-12-04).
## A simulação roda num espaço lógico top-down (física 2D pura) e a camada
## visual projeta posições com iso(x, y) = (x − y, (x + y) / 2).

## Escala de ARTE: texels por unidade (a camada de sprite usa `size_mult / ZOOM`).
const ZOOM: float = 16.0

## Zoom de apresentação da câmera (px de tela por unidade) — enquadramento
## action roguelike (T069): 2 px por texel de arte, nítido com filtro nearest.
const CAMERA_ZOOM: float = 32.0


## Projeta uma posição lógica para o espaço isométrico (unidades de mundo).
static func project(p: Vector2) -> Vector2:
	return Vector2(p.x - p.y, (p.x + p.y) * 0.5)


## Inverte a projeção: espaço de tela → espaço lógico
## (usado para o input do jogador, que é em tela).
static func unproject(s: Vector2) -> Vector2:
	return Vector2(s.x * 0.5 + s.y, -s.x * 0.5 + s.y)
