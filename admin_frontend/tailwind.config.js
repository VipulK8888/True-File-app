/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  darkMode: 'class',
  theme: {
    extend: {
      colors: {
        police: {
          50: '#f0f5ff',
          100: '#e5edff',
          200: '#cddbfe',
          300: '#b4c6fc',
          400: '#8ba2f8',
          500: '#637bf3',
          600: '#3e52e5',
          700: '#2d3bcc',
          800: '#1e289c',
          900: '#0f1754',
          950: '#080d32',
        },
        navy: {
          800: '#111827',
          850: '#0e1626',
          900: '#0b1120',
          950: '#060a14',
        }
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', '-apple-system', 'BlinkMacSystemFont', 'Segoe UI', 'Roboto', 'sans-serif'],
      }
    },
  },
  plugins: [],
}

