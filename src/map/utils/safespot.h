/*
===========================================================================

  Copyright (c) 2026 Living Vanadiel contributors

  This program is free software: you can redistribute it and/or modify
  it under the terms of the GNU General Public License as published by
  the Free Software Foundation, either version 3 of the License, or
  (at your option) any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU General Public License for more details.

  You should have received a copy of the GNU General Public License
  along with this program.  If not, see http://www.gnu.org/licenses/

===========================================================================
*/

#pragma once

#include "common/mmo.h"
#include "common/types/maybe.h"

class CCharEntity;

namespace safespot
{

// Where nothing attacks this character on sight: where it is already, or else the nearest such place it could walk to.
// Empty when there is none within reach.
auto find(const CCharEntity* PChar) -> Maybe<position_t>;

} // namespace safespot
