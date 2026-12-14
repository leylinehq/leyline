import * as React from 'react';

export interface ButtonProps {
  /** primary = ember fill (one per view); secondary = line-strong outline; ghost = text only. Default "primary". */
  variant?: 'primary' | 'secondary' | 'ghost';
  /** md for UI, lg for hero and launch actions. Default "md". */
  size?: 'md' | 'lg';
  /** Optional leading glyph or icon node (decorative; hidden from screen readers). */
  icon?: React.ReactNode;
  /** The label, in sentence case. */
  children: React.ReactNode;
  disabled?: boolean;
  type?: 'button' | 'submit';
  onClick?: (e: React.MouseEvent<HTMLButtonElement>) => void;
  'aria-label'?: string;
  className?: string;
}
export declare function Button(props: ButtonProps): React.ReactElement;

export interface CompatBadgeProps {
  /** Compatibility rating; each renders a glyph and a word. Default "untested". */
  rating?: 'flawless' | 'playable' | 'tweaks' | 'broken' | 'untested';
  /** Tooltip with the reason, e.g. "Needs DXMT backend". */
  note?: string;
  className?: string;
}
export declare function CompatBadge(props: CompatBadgeProps): React.ReactElement;

export interface GameTileProps {
  /** Game title as the publisher writes it. */
  title: string;
  /** Cover art URL (16:9). Omit for the brand placeholder. */
  art?: string;
  rating?: CompatBadgeProps['rating'];
  /** Active graphics backend chip, e.g. "D3DMetal", "DXMT", "DXVK", "wined3d". */
  backend?: string;
  selected?: boolean;
  onPlay?: () => void;
  /** When given, shows a ghost Settings action. */
  onSettings?: () => void;
  className?: string;
}
export declare function GameTile(props: GameTileProps): React.ReactElement;
