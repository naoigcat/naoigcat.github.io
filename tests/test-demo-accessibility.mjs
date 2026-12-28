import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../assets/js/sort-demo.js', import.meta.url), 'utf8');
const window = { matchMedia: () => ({ matches: true }) };
const document = {
  addEventListener() {},
  createTextNode: () => ({}),
  createElement: () => ({}),
};
vm.runInNewContext(source, { window, document });
const demo = window.DemoSort;

function element(attributes) {
  return {
    getAttribute: (key) => attributes[key],
    setAttribute(key, value) { attributes[key] = value; },
  };
}

const view = {
  ...element({}),
  dataset: { emptyText: 'ヒープは空です' },
  classList: { add() {} },
  appendChild(node) { this.message = node.textContent; },
};
for (const render of [demo.renderBinaryTree, demo.renderForest]) {
  render(view, null, { ariaLabel: 'ヒープ' });
  assert.equal(view.getAttribute('aria-label'), 'ヒープ。' + view.message + '。');
}

const nodes = ['2', '1'].map((title) => element({ title, 'data-role': 'swap' }));
const bars = {
  children: nodes,
  removeChild(node) { nodes.splice(nodes.indexOf(node), 1); },
  insertBefore(node, ref) {
    if (nodes.includes(node)) this.removeChild(node);
    nodes.splice(ref == null ? nodes.length : nodes.indexOf(ref), 0, node);
  },
};
demo.syncBarsAccessibility(bars);
await demo.flipAdjacentSwap(bars, 0);
assert.equal(nodes[0].getAttribute('aria-label'), '位置0、値 1、交換対象');
assert.equal(nodes[1].getAttribute('aria-label'), '位置1、値 2、交換対象');
console.log('ok: demo labels match empty views and reordered bars');
