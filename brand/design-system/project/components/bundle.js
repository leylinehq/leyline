/* @ds-bundle: {"format":4,"namespace":"Leyline","components":[{"name":"Button"},{"name":"CompatBadge"},{"name":"GameTile"}]} */
(function () {
  var React = window.React;
  var h = React.createElement;

  function cx() {
    var out = [];
    for (var i = 0; i < arguments.length; i++) if (arguments[i]) out.push(arguments[i]);
    return out.join(' ');
  }

  function Button(props) {
    var variant = props.variant || 'primary';
    var size = props.size || 'md';
    return h('button', {
      type: props.type || 'button',
      className: cx('ley-btn', 'ley-btn--' + variant, 'ley-btn--' + size, props.className),
      disabled: props.disabled,
      onClick: props.onClick,
      'aria-label': props['aria-label']
    }, props.icon ? h('span', { className: 'ley-btn__icon', 'aria-hidden': 'true' }, props.icon) : null,
       h('span', null, props.children));
  }

  var RATINGS = {
    flawless: { glyph: '◆', label: 'Flawless' },
    playable: { glyph: '◈', label: 'Playable' },
    tweaks: { glyph: '◇', label: 'Needs tweaks' },
    broken: { glyph: '✕', label: 'Broken' },
    untested: { glyph: '·', label: 'Untested' }
  };

  function CompatBadge(props) {
    var r = RATINGS[props.rating] || RATINGS.untested;
    return h('span', { className: cx('ley-badge', 'ley-badge--' + (props.rating || 'untested'), props.className),
                        title: props.note || r.label },
      h('span', { className: 'ley-badge__glyph', 'aria-hidden': 'true' }, r.glyph),
      h('span', null, r.label));
  }

  function GameTile(props) {
    var art = props.art
      ? h('img', { className: 'ley-tile__art', src: props.art, alt: '' })
      : h('div', { className: 'ley-tile__art ley-tile__art--empty', 'aria-hidden': 'true' },
          h('span', { className: 'ley-tile__node' }));
    return h('article', { className: cx('ley-tile', props.selected && 'is-selected', props.className) },
      art,
      h('div', { className: 'ley-tile__body' },
        h('h3', { className: 'ley-tile__title' }, props.title),
        h('div', { className: 'ley-tile__meta' },
          h(CompatBadge, { rating: props.rating || 'untested' }),
          props.backend ? h('span', { className: 'ley-chip' }, props.backend) : null),
        h('div', { className: 'ley-tile__actions' },
          h(Button, { variant: 'primary', size: 'md', onClick: props.onPlay, disabled: props.rating === 'broken' },
            props.rating === 'broken' ? 'Not playable' : 'Play'),
          props.onSettings ? h(Button, { variant: 'ghost', size: 'md', onClick: props.onSettings, 'aria-label': 'Game settings' }, 'Settings') : null)));
  }

  window.Leyline = { Button: Button, CompatBadge: CompatBadge, GameTile: GameTile };
})();
