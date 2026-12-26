# v0-piggy-city

This is a [Next.js](https://nextjs.org) project bootstrapped with [v0](https://v0.app).

## Built with v0

This repository is linked to a [v0](https://v0.app) project. You can continue developing by visiting the link below -- start new chats to make changes, and v0 will push commits directly to this repo. Every merge to `main` will automatically deploy.

[Continue working on v0 →](https://v0.app/chat/projects/prj_2rrfTbL8xtoVApDmnWgJotrfgMtL)

## Getting Started

First, run the development server:

```bash
npm run dev
# or
yarn dev
# or
pnpm dev
```

Open [http://localhost:3000](http://localhost:3000) with your browser to see the result.

You can start editing the page by modifying `app/page.tsx`. The page auto-updates as you edit the file.

## Learn More

To learn more, take a look at the following resources:

- [Next.js Documentation](https://nextjs.org/docs) - learn about Next.js features and API.
- [Learn Next.js](https://nextjs.org/learn) - an interactive Next.js tutorial.
- [v0 Documentation](https://v0.app/docs) - learn about v0 and how to use it.

## Godot Port — Monedas (Issue #8)

Implementación en Godot 4 del sistema de monedas coleccionables, pickup, señales hacia Wallet y respawn:

- **`scenes/items/coin.tscn` + `scripts/items/coin.gd` (`Coin`, `Area2D`)**:
  - Detecta solapamiento con Piggy (`body_entered` / `area_entered` verificando grupo `"player"` o nombre `"Piggy"`).
  - Al recolectar: deshabilita colisión de forma diferida, reproduce animación de pickup (`Tween`) y arpegio SFX (`AudioStreamWAV` B5→E6→G6), emite `collected(coin_id, value, zone)` e inicia `RespawnTimer` si `respawn_time > 0`.
  - Al vencer `RespawnTimer`: ejecuta animación pop-in, reactiva monitoreo/colisión y emite `respawned(coin_id)`.
- **`scripts/items/coin_spawner.gd` (`CoinSpawner`, `Node2D`)**:
  - Instancia las 16 monedas del vecindario (`DEFAULT_COIN_SPAWNS`, equivalentes a `components/neighborhood-map.tsx`).
  - Escucha `Coin.collected` / `Coin.respawned`, re-emite `coin_collected`, `coin_respawned`, `all_coins_collected`, y acredita monedas automáticamente si existe el autoload `/root/Wallet` (issue #6).
- **`scenes/items/coin_test.tscn` + `scripts/items/coin_test.gd`**:
  - Escena de prueba standalone con Piggy controlable (`ui_left`/`ui_right`/`ui_up`/`ui_down`) y HUD contador.

### Cómo probar en el editor de Godot 4

1. Abrir el proyecto en **Godot 4.x** (asegurar que `scenes/` y `scripts/` estén dentro de la raíz del proyecto Godot).
2. Abrir `res://scenes/items/coin_test.tscn` y presionar **F6** (*Run Current Scene*).
3. Mover a Piggy con las flechas del teclado sobre cualquier moneda dorada:
   - La moneda reproduce la animación de pickup y el sonido de moneda, desaparece y el HUD incrementa `Wallet` y `Recogidas`.
4. Esperar **5 segundos** (`default_respawn_time = 5.0` en `coin_test.tscn`):
   - La moneda reaparece con animación pop-in, `Recogidas` decrementa y puede volver a recolectarse.
5. Verificar que el panel **Salida (Output)** de Godot no muestre errores ni warnings.

<a href="https://v0.app/chat/api/kiro/clone/leocagli/v0-piggy-city" alt="Open in Kiro"><img src="https://pdgvvgmkdvyeydso.public.blob.vercel-storage.com/open%20in%20kiro.svg?sanitize=true" /></a>
