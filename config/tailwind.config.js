module.exports = {
  content: [
    './app/form_builders/**/*.rb',
    './app/views/**/*.erb',
    './app/helpers/**/*.rb',
    './app/javascript/**/*.js',
    './app/components/**/*.{erb,html,rb}'
  ],
  theme: {
    extend: {
      // Parkour Paris palette. Pairs used for text are WCAG AA, see app/views/design/show.html.erb.
      colors: {
        ink: '#1F1F1F',
        charcoal: '#2B2B2B',
        muted: '#605E5E',
        line: '#E4E1DC',
        control: '#8C877F',
        canvas: '#FAF8F5',
        brand: {
          DEFAULT: '#EB8D00',
          hover: '#D67F00',
          ink: '#9A5200',
          soft: '#FDF1E0'
        },
        success: { DEFAULT: '#1E7A46', soft: '#E8F5EC' },
        warning: { DEFAULT: '#7A4B00', soft: '#FFF4D6' },
        danger: { DEFAULT: '#B42318', soft: '#FDECEA', line: '#F4C7C2' }
      },
      fontFamily: {
        brand: ['Barlow', 'Helvetica Neue', 'Arial', 'sans-serif']
      },
      keyframes: {
        'slide-in-up-out-down': {
          '0%': {
            transform: 'translateY(100%)',
            opacity: '0'
          },
          '5%': {
            transform: 'translateY(0)',
            opacity: '1'
          },
          '95%': {
            transform: 'translateY(0)',
            opacity: '1'
          },
          '100%': {
            transform: 'translateY(100%)',
            opacity: '0'
          }
        },
        'fade-in-up': {
          'from': {
            opacity: '0',
            transform: 'translateY(20px)'
          },
          'to': {
            opacity: '1',
            transform: 'translateY(0)'
          }
        }
      },
      animation: {
        'slide-in-up-out-down': 'slide-in-up-out-down 5s ease-in-out forwards',
        'fade-in-up': 'fade-in-up 0.6s ease-out forwards'
      }
    },
  }
}
