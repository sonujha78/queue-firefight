import http from 'k6/http';
import { check } from 'k6';

export const options = {
  scenarios: {
    orders: {
      executor: 'constant-arrival-rate',
      rate: 30, timeUnit: '1s', duration: '2m',
      preAllocatedVUs: 50,
    },
  },
};

export default function () {
  const res = http.post('http://order-api:8000/orders',
    JSON.stringify({ customer_id: `c${Math.floor(Math.random() * 1000)}`, amount_paise: 49900 }),
    { headers: { 'Content-Type': 'application/json' } });
  check(res, { created: (r) => r.status === 201 });
}
