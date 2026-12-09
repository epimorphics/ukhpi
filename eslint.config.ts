/**
 * ESLint config, from the shared Epimorphics front-end template:
 * https://github.com/epimorphics/front-end-templates/blob/main/eslint.config.ts
 *
 * Keep the `custom-stylistic` rules the same as the template so code looks the
 * same across projects. Rules specific to ukhpi are marked as such.
 */
import { defineConfig } from 'eslint/config'
import globals from 'globals'
import js from '@eslint/js'
import stylistic from '@stylistic/eslint-plugin'
import tseslint from 'typescript-eslint'
import pluginVue from 'eslint-plugin-vue'
import vueParser from 'vue-eslint-parser'
import pluginPlaywright from 'eslint-plugin-playwright'

// Elements whose content may stay on the same line as their tags, e.g.
// <a href="/">Home</a>
const INLINE_ELEMENTS = [
  'a',
  'span',
  'strong',
  'em',
  'b',
  'i',
  'small',
  'abbr',
  'label',
  'code',
  'kbd',
  'samp',
  'sub',
  'sup',
  'time',
]

export default defineConfig([
  // Generated and output folders
  {
    ignores: [
      '**/.yarn/**',
      '**/coverage/**',
      '**/node_modules/**',
      '**/dist/**',
      '**/playwright-report/**',
      '**/test-results/**',
      '**/*.min.js',
      'app/assets/builds/**',
      'app/assets/govuk_template*/**', // ukhpi: vendored GOV.UK template files
      'app/javascript/data/**', // ukhpi: generated location data
      'log/**',
      'public/**',
      'tmp/**',
      'vendor/**',
    ],
  },

  // Presets. Order matters: later entries override earlier ones.
  js.configs.recommended,
  ...tseslint.configs.strict,
  ...pluginVue.configs['flat/vue2-strongly-recommended'],
  stylistic.configs.recommended,
  ...tseslint.configs.stylistic,

  // Parse single-file components with the Vue parser, and their
  // <script lang="ts"> blocks with the TypeScript parser
  {
    files: ['**/*.vue'],
    languageOptions: {
      parser: vueParser,
      parserOptions: {
        parser: tseslint.parser,
        extraFileExtensions: ['.vue'],
        ecmaVersion: 'latest',
        sourceType: 'module',
      },
    },
  },

  // Globals available in every linted file
  {
    languageOptions: {
      globals: {
        ...globals.browser,
        ...globals.node,
        __APP_VERSION__: 'readonly', // ukhpi: defined by vite.config.mts
      },
    },
  },

  // ---------------------------------------------------------------------------
  // Playwright browser tests
  // ---------------------------------------------------------------------------
  {
    ...pluginPlaywright.configs['flat/recommended'],
    files: ['test/playwright/**/*.ts'],
  },

  // ---------------------------------------------------------------------------
  // Custom TypeScript rules
  // ---------------------------------------------------------------------------
  {
    name: 'custom-ts',
    rules: {
      // Import types with `import type`, separately from values
      '@typescript-eslint/consistent-type-imports': ['error', { prefer: 'type-imports', fixStyle: 'separate-type-imports' }],
      // Unused names are errors, unless they start with _ to show they are
      // deliberately unused, e.g. a callback argument you must accept but don't need
      '@typescript-eslint/no-unused-vars': [
        'error',
        {
          args: 'all',
          argsIgnorePattern: '^_',
          caughtErrors: 'all',
          caughtErrorsIgnorePattern: '^_',
          destructuredArrayIgnorePattern: '^_',
          varsIgnorePattern: '^_',
          ignoreRestSiblings: true,
        },
      ],
    },
  },

  // ---------------------------------------------------------------------------
  // Custom Vue rules
  // ---------------------------------------------------------------------------
  {
    name: 'custom-vue',
    rules: {
      'vue/block-order': ['error', { order: ['template', 'script', 'style'] }],
      'vue/component-name-in-template-casing': ['warn', 'PascalCase', { registeredComponentsOnly: false }],
      'vue/custom-event-name-casing': [
        'error',
        'camelCase',
        {
          // Allow custom events to be namespaced with a colon, e.g. item:selected
          ignores: ['/^[a-z]+(?:-[a-z]+)*:[a-z]+(?:-[a-z]+)*$/'],
        },
      ],
      'vue/define-emits-declaration': ['error', 'type-based'],
      'vue/define-props-declaration': ['error', 'type-based'],
      'vue/first-attribute-linebreak': ['error', { singleline: 'beside', multiline: 'below' }],
      'vue/html-button-has-type': ['error', { button: true, submit: true, reset: true }],
      'vue/html-closing-bracket-newline': ['error', { singleline: 'never', multiline: 'always' }],
      'vue/html-indent': ['error', 2],
      'vue/max-attributes-per-line': ['error', { singleline: 1, multiline: 1 }],
      'vue/multiline-html-element-content-newline': [
        'error',
        {
          ignoreWhenEmpty: true,
          allowEmptyLines: false,
          ignores: [...INLINE_ELEMENTS],
        },
      ],
      'vue/no-boolean-default': ['error', 'default-false'],
      'vue/no-empty-component-block': 'error',
      'vue/no-required-prop-with-default': 'error',
      'vue/no-root-v-if': 'error',
      'vue/prefer-separate-static-class': 'error',
      'vue/singleline-html-element-content-newline': [
        'error',
        {
          ignoreWhenNoAttributes: true,
          ignoreWhenEmpty: true,
          ignores: [...INLINE_ELEMENTS],
        },
      ],
    },
  },
  // ukhpi: components are named by their file path, so single-word names are fine
  {
    files: ['app/javascript/**/*.vue'],
    rules: {
      'vue/multi-word-component-names': 'off',
    },
  },

  // ---------------------------------------------------------------------------
  // Custom stylistic rules, shared across repos: keep them the same as the template
  // ---------------------------------------------------------------------------
  {
    name: 'custom-stylistic',
    rules: {
      '@stylistic/arrow-parens': ['warn', 'always'],
      '@stylistic/brace-style': ['error', '1tbs', { allowSingleLine: true }],
      '@stylistic/comma-dangle': ['error', 'always-multiline'],
      '@stylistic/dot-location': ['warn', 'property'],
      '@stylistic/implicit-arrow-linebreak': 'warn',
      '@stylistic/indent-binary-ops': 'warn',
      '@stylistic/indent': ['error', 2],
      '@stylistic/lines-between-class-members': ['error', 'always', { exceptAfterSingleLine: true }],
      '@stylistic/max-statements-per-line': ['warn', { max: 2 }],
      '@stylistic/member-delimiter-style': [
        'error',
        {
          multiline: { delimiter: 'none', requireLast: false },
          singleline: { delimiter: 'comma', requireLast: false },
          multilineDetection: 'brackets',
        },
      ],
      '@stylistic/multiline-comment-style': 'off',
      '@stylistic/multiline-ternary': ['error', 'always-multiline'],
      // Chains of up to 3 calls may stay on one line, e.g. list.filter(f).map(g).join(',')
      '@stylistic/newline-per-chained-call': ['warn', { ignoreChainWithDepth: 3 }],
      // An arrow whose body is a ternary needs it in brackets: (a) => (a ? 1 : 2)
      '@stylistic/no-confusing-arrow': 'warn',
      '@stylistic/no-trailing-spaces': 'warn',
      '@stylistic/operator-linebreak': ['warn', 'before'],
      '@stylistic/padded-blocks': ['warn', 'never'],
      '@stylistic/quote-props': ['error', 'as-needed'],
      '@stylistic/quotes': ['error', 'single'],
      '@stylistic/semi': ['error', 'never'],
      '@stylistic/space-before-function-paren': ['error', 'always'],
      '@stylistic/spaced-comment': 'warn',
      '@stylistic/type-generic-spacing': 'warn',
    },
  },
])
