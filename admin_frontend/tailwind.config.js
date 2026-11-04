/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        'app-obsidian': '#0B0F19',
        'app-gold': '#F5B82A',
        'app-canvas': '#F8FAFC',
        'app-card': '#FFFFFF',
        'app-border': '#E2E8F0',
        'app-text': '#0F172A',
        'app-muted': '#64748B',
        'app-emerald': '#10B981',
        'app-amber': '#F59E0B',
        'app-red': '#EF4444',
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', '-apple-system', 'sans-serif'],
        outfit: ['Outfit', 'sans-serif'],
        mono: ['JetBrains Mono', 'monospace'],
      },
    },
  },
  plugins: [],
}
