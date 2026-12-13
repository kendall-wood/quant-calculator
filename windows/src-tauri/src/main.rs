// Windows build of the calculator: a small always-on-top window.
// Ctrl+Alt+G shows/hides it without taking the keyboard from the app you're in;
// clicking the calculator selects it. Tray icon has Show/hide + Quit.
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use tauri::menu::{Menu, MenuItem};
use tauri::tray::TrayIconBuilder;
use tauri::{AppHandle, Manager, WebviewWindow};
use tauri_plugin_clipboard_manager::ClipboardExt;
use tauri_plugin_global_shortcut::{Code, GlobalShortcutExt, Modifiers, Shortcut, ShortcutState};

fn show_without_focus(w: &WebviewWindow) {
    #[cfg(windows)]
    {
        use windows_sys::Win32::UI::WindowsAndMessaging::{ShowWindow, SW_SHOWNOACTIVATE};
        if let Ok(h) = w.hwnd() {
            unsafe { ShowWindow(h.0 as _, SW_SHOWNOACTIVATE) };
            let _ = w.set_always_on_top(true);
            return;
        }
    }
    let _ = w.show();
}

fn toggle(app: &AppHandle) {
    if let Some(w) = app.get_webview_window("main") {
        if w.is_visible().unwrap_or(false) { let _ = w.hide(); } else { show_without_focus(&w); }
    }
}

#[tauri::command]
fn hide(window: WebviewWindow) { let _ = window.hide(); }

#[tauri::command]
fn copy(app: AppHandle, text: String) { let _ = app.clipboard().write_text(text); }

fn main() {
    tauri::Builder::default()
        // Opening the app again (e.g. clicking its pinned taskbar icon) brings the calculator up.
        .plugin(tauri_plugin_single_instance::init(|app, _, _| {
            if let Some(w) = app.get_webview_window("main") { let _ = w.show(); let _ = w.set_focus(); }
        }))
        .plugin(tauri_plugin_clipboard_manager::init())
        .plugin(
            tauri_plugin_global_shortcut::Builder::new()
                .with_handler(|app, _, e| { if e.state() == ShortcutState::Pressed { toggle(app) } })
                .build(),
        )
        .invoke_handler(tauri::generate_handler![hide, copy])
        .setup(|app| {
            let hotkey = Shortcut::new(Some(Modifiers::CONTROL | Modifiers::ALT), Code::KeyG);
            if let Err(e) = app.global_shortcut().register(hotkey) {
                eprintln!("Ctrl+Alt+G is taken by another app: {e}");
            }
            let toggle_item = MenuItem::with_id(app, "toggle", "Show / hide   Ctrl+Alt+G", true, None::<&str>)?;
            let quit = MenuItem::with_id(app, "quit", "Quit", true, None::<&str>)?;
            TrayIconBuilder::new()
                .icon(app.default_window_icon().unwrap().clone())
                .tooltip("Quant Calculator")
                .menu(&Menu::with_items(app, &[&toggle_item, &quit])?)
                .on_menu_event(|app, e| match e.id.as_ref() {
                    "quit" => app.exit(0),
                    "toggle" => toggle(app),
                    _ => {}
                })
                .build(app)?;
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("failed to start");
}
