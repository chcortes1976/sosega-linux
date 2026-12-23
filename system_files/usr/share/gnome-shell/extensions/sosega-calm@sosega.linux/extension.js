// SOSEGA Linux — Extensión nativa GNOME Shell 48–51 (ESM)
// Pilares: Ceguera temporal (Pomodoro visual), Modo Enfoque (No Molestar + Escala de grises) y Captura rápida.

import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import St from 'gi://St';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import * as QuickSettings from 'resource:///org/gnome/shell/ui/quickSettings.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const NOTIFICATIONS_SCHEMA = 'org.gnome.desktop.notifications';
const EFFECT_NAME = 'sosega-grayscale-effect';

function formatClock(totalSeconds) {
    const safe = Math.max(0, Math.floor(totalSeconds));
    const mins = Math.floor(safe / 60);
    const secs = safe % 60;
    return `${String(mins).padStart(2, '0')}:${String(secs).padStart(2, '0')}`;
}

const SosegaFocusToggle = GObject.registerClass(
class SosegaFocusToggle extends QuickSettings.QuickToggle {
    _init(settings) {
        super._init({
            title: 'Modo Enfoque',
            subtitle: 'Calma visual',
            iconName: 'weather-clear-night-symbolic',
            toggleMode: true,
        });

        this._settings = settings;
        this._syncFromSettings();

        this._settingsId = this._settings.connect('changed::focus-mode', () => {
            this._syncFromSettings();
        });
        this._clickId = this.connect('clicked', () => {
            this._settings.set_boolean('focus-mode', this.checked);
        });
    }

    _syncFromSettings() {
        const active = this._settings.get_boolean('focus-mode');
        if (this.checked !== active)
            this.checked = active;
        this.subtitle = active ? 'Activo · Sin avisos' : 'Desactivado';
    }

    destroy() {
        if (this._settingsId) {
            this._settings.disconnect(this._settingsId);
            this._settingsId = 0;
        }
        if (this._clickId) {
            this.disconnect(this._clickId);
            this._clickId = 0;
        }
        super.destroy();
    }
});

const SosegaFocusIndicator = GObject.registerClass(
class SosegaFocusIndicator extends QuickSettings.SystemIndicator {
    _init(settings) {
        super._init();
        this._settings = settings;
        this._indicator = this._addIndicator();
        this._indicator.iconName = 'weather-clear-night-symbolic';
        this._indicator.visible = settings.get_boolean('focus-mode');

        this._toggle = new SosegaFocusToggle(settings);
        this.quickSettingsItems.push(this._toggle);

        this._settingsId = settings.connect('changed::focus-mode', () => {
            this._indicator.visible = settings.get_boolean('focus-mode');
        });
    }

    destroy() {
        if (this._settingsId) {
            this._settings.disconnect(this._settingsId);
            this._settingsId = 0;
        }
        this.quickSettingsItems.forEach(item => item.destroy());
        super.destroy();
    }
});

const SosegaTimerButton = GObject.registerClass(
class SosegaTimerButton extends PanelMenu.Button {
    _init(settings) {
        super._init(0.5, 'SOSEGA Calma');
        this._settings = settings;
        this._timerId = 0;
        this._isRunning = false;
        this._mode = 'work'; // 'work' | 'break'
        this._remainingSeconds = Math.max(5, settings.get_int('work-minutes')) * 60;

        this._label = new St.Label({
            text: `◯ ${formatClock(this._remainingSeconds)}`,
            y_align: Clutter.ActorAlign.CENTER,
            style_class: 'sosega-timer-pill',
        });
        this.add_child(this._label);

        this._buildMenu();
        this._updateLabel();

        this._focusConn = this._settings.connect('changed::focus-mode', () => {
            this._syncMenuSwitches();
        });
        this._grayConn = this._settings.connect('changed::grayscale-enabled', () => {
            this._syncMenuSwitches();
        });
        this._workConn = this._settings.connect('changed::work-minutes', () => {
            if (!this._isRunning && this._mode === 'work') {
                this._remainingSeconds = this._settings.get_int('work-minutes') * 60;
                this._updateLabel();
            }
        });
    }

    _buildMenu() {
        const header = new PopupMenu.PopupMenuItem('SOSEGA · Ceguera temporal', {reactive: false});
        header.label.add_style_class_name('sosega-menu-header');
        this.menu.addMenuItem(header);

        this._toggleItem = new PopupMenu.PopupMenuItem('Iniciar bloque');
        this._toggleItem.connect('activate', () => this._toggleTimer());
        this.menu.addMenuItem(this._toggleItem);

        const resetItem = new PopupMenu.PopupMenuItem('Reiniciar temporizador');
        resetItem.connect('activate', () => this._resetTimer(this._mode, this._settings.get_int('work-minutes')));
        this.menu.addMenuItem(resetItem);

        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

        const presets = [
            ['15 min · Arranque suave', 15, 'work'],
            ['25 min · Enfoque', 25, 'work'],
            ['45 min · Profundo', 45, 'work'],
            ['5 min · Pausa breve', Math.max(1, this._settings.get_int('break-minutes')), 'break'],
        ];
        for (const [label, minutes, mode] of presets) {
            const item = new PopupMenu.PopupMenuItem(label);
            item.connect('activate', () => {
                if (mode === 'work')
                    this._settings.set_int('work-minutes', minutes);
                this._startPreset(mode, minutes);
            });
            this.menu.addMenuItem(item);
        }

        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

        this._focusSwitch = new PopupMenu.PopupSwitchMenuItem(
            'Modo Enfoque (No Molestar)',
            this._settings.get_boolean('focus-mode')
        );
        this._focusSwitch.connect('toggled', (_item, state) => {
            this._settings.set_boolean('focus-mode', state);
        });
        this.menu.addMenuItem(this._focusSwitch);

        this._graySwitch = new PopupMenu.PopupSwitchMenuItem(
            'Escala de grises',
            this._settings.get_boolean('grayscale-enabled')
        );
        this._graySwitch.connect('toggled', (_item, state) => {
            this._settings.set_boolean('grayscale-enabled', state);
        });
        this.menu.addMenuItem(this._graySwitch);

        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

        const captureItem = new PopupMenu.PopupMenuItem('Captura rápida (Super+Shift+N)');
        captureItem.connect('activate', () => this._launchCommand(['/usr/bin/sosega-capture']));
        this.menu.addMenuItem(captureItem);

        const blanketItem = new PopupMenu.PopupMenuItem('Abrir Blanket (Ruido marrón)');
        blanketItem.connect('activate', () =>
            this._launchCommand(['flatpak', 'run', 'com.rafaelmardojai.Blanket'])
        );
        this.menu.addMenuItem(blanketItem);
    }

    _syncMenuSwitches() {
        if (this._focusSwitch)
            this._focusSwitch.setToggleState(this._settings.get_boolean('focus-mode'));
        if (this._graySwitch)
            this._graySwitch.setToggleState(this._settings.get_boolean('grayscale-enabled'));
    }

    _launchCommand(argv) {
        try {
            const proc = new Gio.Subprocess({argv, flags: Gio.SubprocessFlags.NONE});
            proc.init(null);
        } catch (err) {
            console.warn(`SOSEGA: no se pudo ejecutar ${argv.join(' ')}: ${err}`);
        }
    }

    _startPreset(mode, minutes) {
        this._stopTicking();
        this._mode = mode;
        this._remainingSeconds = Math.max(1, minutes) * 60;
        this._isRunning = true;
        this._startTicking();
        this._updateLabel();
    }

    _toggleTimer() {
        if (this._isRunning) {
            this._stopTicking();
            this._isRunning = false;
        } else {
            if (this._remainingSeconds <= 0) {
                const mins = this._mode === 'work'
                    ? this._settings.get_int('work-minutes')
                    : this._settings.get_int('break-minutes');
                this._remainingSeconds = Math.max(1, mins) * 60;
            }
            this._isRunning = true;
            this._startTicking();
        }
        this._updateLabel();
    }

    _resetTimer(mode, minutes) {
        this._stopTicking();
        this._isRunning = false;
        this._mode = mode;
        this._remainingSeconds = Math.max(1, minutes) * 60;
        this._updateLabel();
    }

    _startTicking() {
        this._stopTicking();
        this._timerId = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 1, () => {
            if (!this._isRunning)
                return GLib.SOURCE_REMOVE;

            this._remainingSeconds -= 1;
            if (this._remainingSeconds <= 0) {
                this._onCycleComplete();
                return GLib.SOURCE_REMOVE;
            }
            this._updateLabel();
            return GLib.SOURCE_CONTINUE;
        });
    }

    _stopTicking() {
        if (this._timerId) {
            GLib.source_remove(this._timerId);
            this._timerId = 0;
        }
    }

    _onCycleComplete() {
        this._timerId = 0;
        this._isRunning = false;

        const finishedWork = this._mode === 'work';
        if (this._settings.get_boolean('gentle-reminders')) {
            if (finishedWork) {
                Main.notify(
                    'SOSEGA · Momento de pausa',
                    'Buen avance. Estira los hombros, bebe agua y descansa la vista unos minutos.'
                );
            } else {
                Main.notify(
                    'SOSEGA · Pausa completada',
                    'Cuando estés listo, inicia otro bloque suave de enfoque.'
                );
            }
        }

        if (finishedWork) {
            this._mode = 'break';
            this._remainingSeconds = Math.max(1, this._settings.get_int('break-minutes')) * 60;
        } else {
            this._mode = 'work';
            this._remainingSeconds = Math.max(5, this._settings.get_int('work-minutes')) * 60;
        }
        this._updateLabel();
    }

    _updateLabel() {
        const symbol = this._isRunning ? (this._mode === 'break' ? '◐' : '●') : '◯';
        this._label.text = `${symbol} ${formatClock(this._remainingSeconds)}`;

        this._label.remove_style_class_name('sosega-running');
        this._label.remove_style_class_name('sosega-break');
        this._label.remove_style_class_name('sosega-paused');

        if (this._isRunning) {
            this._label.add_style_class_name(this._mode === 'break' ? 'sosega-break' : 'sosega-running');
            this._toggleItem.label.text = 'Pausar bloque';
        } else {
            this._label.add_style_class_name('sosega-paused');
            this._toggleItem.label.text = 'Iniciar bloque';
        }
    }

    destroy() {
        this._stopTicking();
        if (this._focusConn) {
            this._settings.disconnect(this._focusConn);
            this._focusConn = 0;
        }
        if (this._grayConn) {
            this._settings.disconnect(this._grayConn);
            this._grayConn = 0;
        }
        if (this._workConn) {
            this._settings.disconnect(this._workConn);
            this._workConn = 0;
        }
        super.destroy();
    }
});

export default class SosegaCalmExtension extends Extension {
    enable() {
        this._settings = this.getSettings();
        this._notifSettings = new Gio.Settings({schema_id: NOTIFICATIONS_SCHEMA});
        this._previousBanners = this._notifSettings.get_boolean('show-banners');
        this._grayscaleEffect = null;

        this._timerButton = new SosegaTimerButton(this._settings);
        Main.panel.addToStatusArea(this.uuid, this._timerButton, 1, 'center');

        this._indicator = new SosegaFocusIndicator(this._settings);
        Main.panel.statusArea.quickSettings.addExternalIndicator(this._indicator);

        this._focusConn = this._settings.connect('changed::focus-mode', () => this._applyModes());
        this._grayConn = this._settings.connect('changed::grayscale-enabled', () => this._applyGrayscale());

        this._applyModes();
        this._applyGrayscale();
    }

    _applyModes() {
        const focusActive = this._settings.get_boolean('focus-mode');
        if (focusActive) {
            this._previousBanners = this._notifSettings.get_boolean('show-banners');
            this._notifSettings.set_boolean('show-banners', false);
        } else {
            this._notifSettings.set_boolean('show-banners', this._previousBanners !== false);
        }
    }

    _applyGrayscale() {
        const enabled = this._settings.get_boolean('grayscale-enabled');
        if (enabled) {
            if (!this._grayscaleEffect) {
                this._grayscaleEffect = new Clutter.DesaturateEffect({factor: 1.0});
                Main.uiGroup.add_effect_with_name(EFFECT_NAME, this._grayscaleEffect);
            }
        } else if (this._grayscaleEffect) {
            Main.uiGroup.remove_effect_by_name(EFFECT_NAME);
            this._grayscaleEffect = null;
        }
    }

    disable() {
        if (this._focusConn) {
            this._settings.disconnect(this._focusConn);
            this._focusConn = 0;
        }
        if (this._grayConn) {
            this._settings.disconnect(this._grayConn);
            this._grayConn = 0;
        }
        if (this._grayscaleEffect) {
            Main.uiGroup.remove_effect_by_name(EFFECT_NAME);
            this._grayscaleEffect = null;
        }
        if (this._notifSettings) {
            this._notifSettings.set_boolean('show-banners', true);
            this._notifSettings = null;
        }
        if (this._indicator) {
            this._indicator.destroy();
            this._indicator = null;
        }
        if (this._timerButton) {
            this._timerButton.destroy();
            this._timerButton = null;
        }
        this._settings = null;
    }
}
