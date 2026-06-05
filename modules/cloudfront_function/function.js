import cf from 'cloudfront';

const kvs = cf.kvs();

async function handler(event) {
    var request = event.request;
    var host = request.headers.host.value;

    var tenant = "unknown";

    try {
        tenant = await kvs.get(host);
    } catch (e) {
        // If domain not found, keep default value
        tenant = "unknown";
    }

    request.headers['x-tenant'] = { value: tenant };

    return request;
}