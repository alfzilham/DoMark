import astro from 'eslint-plugin-astro';
import tseslint from 'typescript-eslint';

export default [
  { ignores: ['dist/', '.astro/', 'docs/', 'node_modules/', '.shots/'] },
  ...tseslint.configs.recommended,
  ...astro.configs.recommended,
];
