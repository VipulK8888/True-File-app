/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        // TrueFile Mobile App Color Palette
        app: {
          obsidian: '#0B0F19',     // Primary Dark / AppBar / Main Buttons
          gold: '#F5B82A',         // TrueFile Secondary Gold Accent
          goldLight: '#FEF3C7',    // Light Gold Tint
          canvas: '#F8FAFC',       // App Scaffold Background
          card: '#FFFFFF',         // Card Background
          border: '#E2E8F0',       // Light Card & Field Border
          borderDark: '#CBD5E1',   // Stronger Border
          text: '#0F172A',         // Primary Heading Text
          muted: '#64748B',        // Subtitle / Label Secondary Text
          mutedLight: '#94A3B8',   // Light muted text
          emerald: '#10B981',      // Approved Status
          emeraldLight: '#ECFDF5', // Approved Chip BG
          amber: '#F59E0B',        // Pending Status
          amberLight: '#FFFBEB',   // Pending Chip BG
          red: '#EF4444',          // Rejected Status
          redLight: '#FEF2F2',     // Rejected Chip BG
        },
      },
      fontFamily: {
        sans: ['Inter', 'system-ui', '-apple-system', 'sans-serif'],
        outfit: ['Outfit', 'sans-serif'],
        mono: ['JetBrains Mono', 'monospace'],
      },
      boxShadow: {
        'card': '0 2px 8px -1px rgba(0, 0, 0, 0.04), 0 1px 4px -1px rgba(0, 0, 0, 0.02)',
        'card-hover': '0 8px 16px -2px rgba(0, 0, 0, 0.06), 0 2px 6px -1px rgba(0, 0, 0, 0.03)',
        'btn': '0 4px 14px rgba(11, 15, 25, 0.25)',
      }
    },
  },
  plugins: [],
}
