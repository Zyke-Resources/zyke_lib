export interface KeybindItemData {
	label: string;
	// The caps of the keys, such as ["LMB"]
	keys: string[];
}

export interface KeybindBarItem {
	label: string;
	// The inventory icon, an nui:// path
	image?: string;
	// How many there are, left out for none shown
	amount?: number;
}

export interface KeybindBar {
	items: KeybindBarItem[];
	// From 0, -1 for none
	selected: number;
}

export interface KeybindMarksData {
	// How many of them are lit
	left: number;
	total: number;
}

export type KeybindPosition = "bottom-left" | "bottom-center" | "bottom-right" | "center-left";

export interface KeybindPanelData {
	items: KeybindItemData[];
	title?: string;
	// Shown beside the title, in red when danger is set
	detail?: { text: string; danger?: boolean };
	// One for each thing there is, at the end of the title's row
	marks?: KeybindMarksData;
	// Why what the panel is about can not be done, floating above it
	warning?: string;
	// What to do next, floating above it; a warning takes its place
	hint?: string;
	position: KeybindPosition;
	// A row of items over the panel
	bar?: KeybindBar;
	// Percent of the screen's width the panel may take before its keys wrap, 80 when left out
	maxWidth?: number;
}

export interface KeybindPanelEntry {
	// The resource's name and a number
	id: string;
	data: KeybindPanelData;
}