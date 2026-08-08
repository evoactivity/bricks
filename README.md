# bricks

An Ember library/addon created with `ember.nvp`.

## Getting Started

### Prerequisites

- Node.js >= 24
- pnpm

### Development & Building

To build the library:

```sh
pnpm build
```

## Features & Tooling

### GitHub Actions

Continuous Integration (CI) is configured under `.github/workflows/ci.yml` for automated testing and linting.

### Prettier

Code formatting is managed with [Prettier](https://prettier.io/).

- `pnpm format` - Format code
- `pnpm lint:prettier` - Check code formatting

### TypeScript

This project uses TypeScript and Glint for static type checking.

- `pnpm lint:types` - Typecheck code with Glint/TypeScript
