import http from 'k6/http';
import { check } from 'k6';

export const options = {
    scenarios: {
        "load_test_requests": {
            executor: 'ramping-arrival-rate',
            preAllocatedVUs: 50,
            maxVus: 1000,
            startRate: 50,
            timeUnit: '1s',
            stages: [
                { target: 500, duration: '30s' },
                { target: 500, duration: '30s' },
                { target: 500, duration: '2m' },
                { target: 100, duration: '30s' },
                { target: 50, duration: '30s' },
            ],
        },
    }
};

export default function () {
    let res = http.get('http://luck-of-the-day.internal.kim.tec.br/luck-of-the-day/luck');
    check(res, { "status is 200": (res) => res.status === 200 });
}
