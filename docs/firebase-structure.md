# Firebase Realtime Database Structure

The ESP32 and Flutter app communicate through REST requests to the following JSON tree:

```text
smartHome/
├── controls/
│   ├── led: boolean
│   ├── fan: boolean
│   ├── doorCm: number
│   └── fanHoldSec: number
├── state/
│   ├── online: boolean
│   ├── fire: boolean
│   ├── gas: boolean
│   ├── distance: number
│   ├── doorOpen: boolean
│   ├── led: boolean
│   ├── fan: boolean
│   └── buzzer: boolean
├── history/
│   └── <push-id>/
│       ├── fire: boolean
│       ├── gas: boolean
│       ├── distance: number
│       ├── doorOpen: boolean
│       ├── led: boolean
│       ├── fan: boolean
│       ├── buzzer: boolean
│       └── ts: server timestamp
├── events/
│   └── <push-id>/
│       ├── type: string
│       ├── value: boolean
│       └── ts: server timestamp
└── commands/
    └── <push-id>/
        ├── device: string
        ├── value: boolean or number
        ├── source: string
        └── ts: server timestamp
```

## Ownership

- Flutter writes `controls` and app command records.
- The ESP32 reads `controls`.
- The ESP32 writes `state`, `history`, and `events`.
- The ESP32 also logs commands received through its local web-control page.

## Security

The course prototype was developed with temporary test-mode access. A production version should use Firebase Authentication and restrictive rules so each authenticated user can access only their own device data.
