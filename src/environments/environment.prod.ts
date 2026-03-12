// Production environment configuration
export const environment = {
  production: true,
  apiBaseUrl: 'https://epavlenko.dev/api',
  apiEndpoints: {
    createCheckoutSession: '/payment/create-checkout-session',
    createPaymentIntent: '/payment/create-payment-intent',
    getCheckoutSession: '/payment/checkout-session',
    verifyPayment: '/payment/session/{sessionId}'
  },
  stripe: {
    publishableKey: 'pk_test_51T2kml2Q4szU1xK8TpJbYowOtnotgnwahoMT06RWwQd57QHksOmFyGUnKTceWeS4KhZZOWtl14WxUbUxz4zk752F00cc9TGkQH'
  }
};

