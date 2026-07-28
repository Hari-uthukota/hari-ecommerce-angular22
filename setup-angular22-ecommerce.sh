#!/usr/bin/env bash
###############################################################################
# Angular 22 E-Commerce — Professional Initial Setup
#
# Run this from inside the folder you want the project in
# (e.g. your existing git repo root, or a fresh empty folder).
#
# Usage:
#   chmod +x setup-angular22-ecommerce.sh
#   ./setup-angular22-ecommerce.sh my-app-name
###############################################################################
set -euo pipefail

APP_NAME="${1:-shop-app}"
echo "🚀 Setting up Angular 22 e-commerce project: $APP_NAME"

###############################################################################
# 1. Generate the Angular workspace
###############################################################################
# --directory=. scaffolds into the CURRENT folder (no nested subfolder)
# Remove --directory=. if you want it in its own new folder instead.
ng new "$APP_NAME" \
  --directory=. \
  --routing \
  --style=scss \
  --strict \
  --ssr \
  --skip-git

echo "✅ Angular workspace created"

###############################################################################
# 2. ESLint + Prettier (code quality)
###############################################################################
ng add @angular-eslint/schematics --skip-confirmation

npm install -D prettier eslint-config-prettier eslint-plugin-prettier

cat > .prettierrc <<'EOF'
{
  "singleQuote": true,
  "trailingComma": "all",
  "printWidth": 100,
  "tabWidth": 2,
  "semi": true,
  "arrowParens": "always"
}
EOF

cat > .prettierignore <<'EOF'
dist
coverage
node_modules
.angular
EOF

echo "✅ ESLint + Prettier configured"

###############################################################################
# 3. Git hooks — Husky, lint-staged, Commitlint
###############################################################################
npm install -D husky lint-staged @commitlint/cli @commitlint/config-conventional

npx husky init

cat > .husky/pre-commit <<'EOF'
npx lint-staged
EOF
chmod +x .husky/pre-commit

cat > .husky/commit-msg <<'EOF'
npx --no-install commitlint --edit "$1"
EOF
chmod +x .husky/commit-msg

cat > commitlint.config.js <<'EOF'
module.exports = { extends: ['@commitlint/config-conventional'] };
EOF

cat > .lintstagedrc.json <<'EOF'
{
  "*.{ts,html}": ["eslint --fix"],
  "*.{ts,html,scss,json,md}": ["prettier --write"]
}
EOF

echo "✅ Husky + lint-staged + commitlint configured"

###############################################################################
# 4. Tailwind CSS
###############################################################################
npm install -D tailwindcss @tailwindcss/postcss postcss

cat > .postcssrc.json <<'EOF'
{
  "plugins": {
    "@tailwindcss/postcss": {}
  }
}
EOF

cat > src/styles.scss <<'EOF'
@import "tailwindcss";

/* Design tokens */
:root {
  --color-primary: #111827;
  --color-accent: #2563eb;
  --font-base: 'Inter', sans-serif;
}
EOF

echo "✅ Tailwind CSS configured"

###############################################################################
# 5. State management — NgRx SignalStore
###############################################################################
npm install @ngrx/signals @ngrx/operators

echo "✅ NgRx SignalStore installed"

###############################################################################
# 6. Testing — Playwright for e2e (Vitest is default unit runner in Angular 22)
###############################################################################
npm init playwright@latest -- --yes --quiet || true

echo "✅ Playwright e2e testing installed"

###############################################################################
# 7. Feature-based folder structure
###############################################################################
mkdir -p src/app/core/{services,guards,interceptors,models}
mkdir -p src/app/shared/{components,pipes,directives,utils}
mkdir -p src/app/layout/{header,footer,nav}
mkdir -p src/app/features/product-catalog/{components,services,store}
mkdir -p src/app/features/product-detail/{components,services}
mkdir -p src/app/features/cart/{components,services,store}
mkdir -p src/app/features/checkout/{components,services}
mkdir -p src/app/features/auth/{components,services,guards}
mkdir -p src/app/features/orders/{components,services}
mkdir -p src/app/features/account/{components,services}

# .gitkeep so empty folders survive in git
find src/app/core src/app/shared src/app/layout src/app/features -type d -empty -exec touch {}/.gitkeep \;

echo "✅ Feature-based folder structure created"

###############################################################################
# 8. TypeScript path aliases
###############################################################################
node -e "
const fs = require('fs');
const path = 'tsconfig.json';
const tsconfig = JSON.parse(fs.readFileSync(path, 'utf8'));
tsconfig.compilerOptions.paths = {
  '@core/*': ['src/app/core/*'],
  '@shared/*': ['src/app/shared/*'],
  '@features/*': ['src/app/features/*'],
  '@layout/*': ['src/app/layout/*'],
  '@env/*': ['src/environments/*']
};
tsconfig.compilerOptions.baseUrl = '.';
fs.writeFileSync(path, JSON.stringify(tsconfig, null, 2));
"

echo "✅ Path aliases added to tsconfig.json"

###############################################################################
# 9. Environment config
###############################################################################
mkdir -p src/environments
cat > src/environments/environment.ts <<'EOF'
export const environment = {
  production: false,
  apiUrl: 'http://localhost:3000/api',
  stripePublicKey: '',
};
EOF

cat > src/environments/environment.prod.ts <<'EOF'
export const environment = {
  production: true,
  apiUrl: 'https://api.yourshop.com/api',
  stripePublicKey: '',
};
EOF

echo "✅ Environment files created"

###############################################################################
# 10. GitHub Actions CI
###############################################################################
mkdir -p .github/workflows
cat > .github/workflows/ci.yml <<'EOF'
name: CI

on:
  pull_request:
  push:
    branches: [main]

jobs:
  build-and-test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 20
          cache: 'npm'
      - run: npm ci
      - run: npm run lint
      - run: npm run test -- --watch=false --browsers=ChromeHeadless
      - run: npm run build -- --configuration production
EOF

echo "✅ GitHub Actions CI workflow added"

###############################################################################
# 11. Dockerfile (multi-stage, for SSR build)
###############################################################################
cat > Dockerfile <<'EOF'
# Build stage
FROM node:20-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build -- --configuration production

# Run stage (SSR)
FROM node:20-alpine
WORKDIR /app
COPY --from=build /app/dist ./dist
COPY --from=build /app/node_modules ./node_modules
EXPOSE 4000
CMD ["node", "dist/APP_NAME_PLACEHOLDER/server/server.mjs"]
EOF
sed -i.bak "s/APP_NAME_PLACEHOLDER/$APP_NAME/" Dockerfile && rm Dockerfile.bak

echo "✅ Dockerfile created"

###############################################################################
# Done
###############################################################################
echo ""
echo "🎉 Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Review .prettierrc / eslint config to match team style"
echo "  2. Set real values in src/environments/*.ts"
echo "  3. git init && git add . && git commit -m 'chore: initial setup'"
echo "  4. ng serve"
