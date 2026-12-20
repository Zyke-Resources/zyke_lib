import type { KeybindMarksData } from "./types";

// A bottle sipped 30 times would fill the row, so above this a mark stands for more than one
const maxMarks = 12;

const KeybindMarks = ({ left, total }: KeybindMarksData) => {
	const marks = Math.min(total, maxMarks);
	const lit = Math.ceil((left / total) * marks);

	return (
		<div className="keybinds-marks">
			{Array.from({ length: marks }, (_, index) => (
				<i key={index} className={index < lit ? "keybinds-mark keybinds-mark-lit" : "keybinds-mark"} />
			))}
		</div>
	);
};

export default KeybindMarks;
