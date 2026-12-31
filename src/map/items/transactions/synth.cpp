/*
===========================================================================

  Copyright (c) 2026 LandSandBoat Dev Teams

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

#include "synth.h"

#include "common/logging.h"
#include "common/xirand.h"

#include "data/enums/item_flag.h"
#include "data/enums/mod.h"
#include "entities/char_entity.h"
#include "enums/chat_message_type.h"
#include "enums/item_lockflg.h"
#include "item_container.h"
#include "items/item.h"
#include "items/item_equipment.h"
#include "packets/s2c/0x017_chat_std.h"
#include "packets/s2c/0x01d_item_same.h"
#include "packets/s2c/0x01f_item_list.h"
#include "packets/s2c/0x020_item_attr.h"
#include "utils/charutils.h"

#include <algorithm>
#include <array>
#include <string_view>
#include <vector>

namespace
{

// A bonus that the client knows how to show. The id comes from augments.sql, where the stored value 0 means one step.
struct Bonus
{
    uint16           augment{};
    xi::Mod          mod{};
    uint8            step{}; // how much more than the smallest bonus
    bool             weapon{};
    bool             armor{};
    std::string_view name;
};

constexpr std::array bonuses = {
    Bonus{ 1, xi::Mod::HP, 5, false, true, "HP" },
    Bonus{ 9, xi::Mod::MP, 5, false, false, "MP" },
    Bonus{ 23, xi::Mod::ACC, 2, true, false, "Accuracy" },
    Bonus{ 25, xi::Mod::ATT, 2, true, false, "Attack" },
    Bonus{ 27, xi::Mod::RACC, 2, false, false, "Ranged Accuracy" },
    Bonus{ 29, xi::Mod::RATT, 2, false, false, "Ranged Attack" },
    Bonus{ 31, xi::Mod::EVA, 2, false, true, "Evasion" },
    Bonus{ 33, xi::Mod::DEF, 2, false, true, "DEF" },
    Bonus{ 35, xi::Mod::MACC, 1, false, false, "Magic Accuracy" },
    Bonus{ 512, xi::Mod::STR, 1, true, true, "STR" },
    Bonus{ 513, xi::Mod::DEX, 1, true, true, "DEX" },
    Bonus{ 514, xi::Mod::VIT, 1, false, true, "VIT" },
    Bonus{ 515, xi::Mod::AGI, 1, false, true, "AGI" },
    Bonus{ 516, xi::Mod::INT, 1, false, true, "INT" },
    Bonus{ 517, xi::Mod::MND, 1, false, true, "MND" },
    Bonus{ 518, xi::Mod::CHR, 1, false, true, "CHR" },
};

// More of something the piece already gives, or else something that suits its kind
auto pickBonus(const CItemEquipment* PItem) -> const Bonus&
{
    std::vector<const Bonus*> fitting;
    for (const auto& bonus : bonuses)
    {
        const bool given = std::ranges::any_of(PItem->modList,
                                               [&bonus](const CModifier& modifier)
                                               {
                                                   // every armor has DEF, so that says nothing about it
                                                   return modifier.getModID() == bonus.mod && modifier.getModAmount() > 0 && bonus.mod != xi::Mod::DEF;
                                               });
        if (given)
        {
            fitting.push_back(&bonus);
        }
    }

    if (fitting.empty())
    {
        const bool isWeapon = PItem->isType(ITEM_WEAPON);
        for (const auto& bonus : bonuses)
        {
            if ((isWeapon && bonus.weapon) || (!isWeapon && bonus.armor))
            {
                fitting.push_back(&bonus);
            }
        }
    }

    return *xirand::GetRandomElement(fitting);
}

// unlocks the ingredients that are still claimed
void unlockAll(CCharEntity* PChar, const std::vector<ItemId>& claims)
{
    for (const auto& claimed : claims)
    {
        if (auto* PItem = claimed.resolve())
        {
            PChar->pushPacket<GP_SERV_COMMAND_ITEM_LIST>(PItem, ItemLockFlg::Normal);
        }
    }
}

} // namespace

SynthTransaction::SynthTransaction(xi::Badge<SynthTransaction>, CCharEntity* player)
: player_(player)
{
}

SynthTransaction::~SynthTransaction()
{
    this->rollbackIfOpen();
}

auto SynthTransaction::start(CCharEntity* player, const SynthOffer& offer) -> std::unique_ptr<SynthTransaction>
{
    if (!player)
    {
        ShowWarningFmt("SynthTransaction::start: null player");
        return nullptr;
    }

    const auto* container = player->getStorage(xi::Container::Inventory);
    if (!container || offer.crystal.invSlot == 0xFF)
    {
        ShowWarningFmt("SynthTransaction::start: {} has no inventory or invalid crystal slot ({})",
                       player->getName(),
                       offer.crystal.invSlot);
        return nullptr;
    }

    auto transaction = std::unique_ptr<SynthTransaction>(new SynthTransaction(xi::Badge<SynthTransaction>{}, player));

    // clears the slots so the rollback in the destructor consumes nothing. reversible() is false, so without this a refused start would still charge the ingredients
    const auto abandon = [&transaction]() -> std::unique_ptr<SynthTransaction>
    {
        transaction->slots_ = {};

        return nullptr;
    };

    // the result needs a free slot
    if (container->GetFreeSlotsCount() == 0)
    {
        ShowWarningFmt("SynthTransaction::start: {} has no free inventory slot", player->getName());
        return abandon();
    }

    auto* crystalItem = container->GetItem(offer.crystal.invSlot);

    const auto crystalClaim = transaction->claimAndLock(crystalItem);
    if (!crystalClaim.isSet())
    {
        ShowWarningFmt("SynthTransaction::start: {} could not claim crystal {} at slot {}",
                       player->getName(),
                       offer.crystal.itemId,
                       offer.crystal.invSlot);
        return abandon();
    }

    transaction->slots_[0] = Slot{ .claimed = crystalClaim, .itemId = offer.crystal.itemId, .saved = false };

    for (size_t i = 0; i < offer.ingredients.size(); ++i)
    {
        const auto& ing = offer.ingredients[i];
        if (ing.invSlot == 0xFF)
        {
            continue;
        }

        if (ing.invSlot == offer.crystal.invSlot)
        {
            ShowWarningFmt("SynthTransaction::start: {} ingredient entry {} aliases crystal slot {}",
                           player->getName(),
                           i,
                           ing.invSlot);
            return abandon();
        }

        auto* item = container->GetItem(ing.invSlot);
        if (!item)
        {
            continue;
        }

        const auto claimed = transaction->claimAndLock(item);
        if (!claimed.isSet())
        {
            ShowWarningFmt("SynthTransaction::start: {} could not claim ingredient {} at slot {} (entry {})",
                           player->getName(),
                           ing.itemId,
                           ing.invSlot,
                           i);
            return abandon();
        }

        transaction->slots_[i + 1] = Slot{ .claimed = claimed, .itemId = ing.itemId, .saved = false };
    }

    return transaction;
}

// Crystal is always consumed/rendered early
void SynthTransaction::consumeCrystal()
{
    auto& slot = this->slots_[0];
    if (!slot.claimed.isSet())
    {
        return;
    }

    const auto crystalSlot = slot.claimed.slot;

    if (!slot.claimed.resolve() || !Transaction::take(this->player_, xi::Container::Inventory, crystalSlot, 1))
    {
        ShowErrorFmt("SynthTransaction: {} kept the crystal in slot {}", this->player_->getName(), crystalSlot);
    }
    else
    {
        // only one crystal is used, so the rest of the stack goes back to the player now
        this->release(slot.claimed);
    }

    slot.claimed.clean();
}

void SynthTransaction::markSaved(const uint8 ingredientIdx)
{
    this->slots_[ingredientIdx + 1].saved = true;
}

void SynthTransaction::setResultDelivery(const CCraftState::Result result)
{
    pendingResult_ = result;
}

void SynthTransaction::setCritical()
{
    critical_ = true;
}

auto SynthTransaction::heldSlots(const xi::Container location) const -> uint8
{
    if (location != xi::Container::Inventory || this->delivering_)
    {
        return 0;
    }

    return 1;
}

// Synthesis is complete: consume all ingredients not explicitly saved and deliver result
auto SynthTransaction::doCommit() -> bool
{
    // free the held slot so the result can take it
    this->delivering_ = true;

    std::array<uint8, MAX_CONTAINER_SIZE> consumePerSlot{};
    for (const auto& s : this->slots_)
    {
        if (s.claimed.resolve() && !s.saved && s.claimed.slot < consumePerSlot.size())
        {
            consumePerSlot[s.claimed.slot] += 1;
        }
    }

    for (size_t s = 0; s < consumePerSlot.size(); ++s)
    {
        const uint8 toConsume = consumePerSlot[s];
        if (toConsume == 0)
        {
            continue;
        }

        if (!Transaction::take(this->player_, xi::Container::Inventory, static_cast<uint8>(s), toConsume))
        {
            ShowErrorFmt("SynthTransaction: {} kept {} of the ingredient in slot {}", this->player_->getName(), toConsume, s);
        }
    }

    unlockAll(this->player_, this->claims());

    if (pendingResult_)
    {
        const auto result     = *pendingResult_;
        const auto resultSlot = this->give(this->player_, xi::Container::Inventory, result.itemId, result.qty);
        if (!resultSlot)
        {
            ShowErrorFmt("SynthTransaction: {} had no room for result {}, the ingredients are already spent", this->player_->getName(), result.itemId);
        }
        else
        {
            CItem* PItem = this->player_->getStorage(xi::Container::Inventory)->GetItem(*resultSlot);
            if (PItem && PItem->hasFlag(xi::ItemFlag::Inscribable) && this->slots_[0].itemId > 0x1080)
            {
                PItem->setSignature(this->player_->name);
                db::preparedStmt("UPDATE char_inventory SET signature = ? WHERE charid = ? AND location = 0 AND slot = ? LIMIT 1",
                                 this->player_->name,
                                 this->player_->id,
                                 *resultSlot);
            }

            if (PItem && this->critical_)
            {
                this->deliverCritical(PItem, result.qty);
            }

            this->player_->pushPacket<GP_SERV_COMMAND_ITEM_ATTR>(PItem, xi::Container::Inventory, *resultSlot);
        }

        this->player_->pushPacket<GP_SERV_COMMAND_ITEM_SAME>(this->player_);
    }

    return true;
}

void SynthTransaction::deliverCritical(CItem* item, const uint8 quantity)
{
    const auto tell = [this](const std::string& message)
    {
        this->player_->pushPacket<GP_SERV_COMMAND_CHAT_STD>(this->player_, CHAT_MESSAGE_TYPE::MESSAGE_SYSTEM_3, message);
    };

    if (item->getStackSize() > 1 || !item->isType(ITEM_EQUIPMENT))
    {
        const bool usedUp = item->getStackSize() > 1 || item->isType(ITEM_USABLE);
        if (usedUp && !item->hasFlag(xi::ItemFlag::Rare) && this->give(this->player_, xi::Container::Inventory, item->getID(), quantity))
        {
            tell(fmt::format("Critical success! You made {} extra.", quantity));
        }

        return;
    }

    // charges and augments are stored in the same place
    auto* PEquipment = dynamic_cast<CItemEquipment*>(item);
    if (!PEquipment || PEquipment->isSubType(ITEM_CHARGED) || PEquipment->isSubType(ITEM_AUGMENTED))
    {
        return;
    }

    const auto& bonus  = pickBonus(PEquipment);
    const uint8 amount = static_cast<uint8>((1 + PEquipment->getReqLvl() / 25) * bonus.step);

    PEquipment->setAugment(0, bonus.augment, amount - 1);
    db::preparedStmt("UPDATE char_inventory SET extra = ? WHERE charid = ? AND location = 0 AND slot = ? LIMIT 1",
                     PEquipment->m_extra,
                     this->player_->id,
                     PEquipment->getSlotID());

    tell(fmt::format("Critical success! It has a bonus: {}+{}.", bonus.name, amount));
}

// Synth rollbacks LOSE EVERYTHING on purpose: the ingredients are spent the moment the synth starts, so disconnecting mid-craft must not hand them back
auto SynthTransaction::reversible() const -> bool
{
    return false;
}

void SynthTransaction::doRollback()
{
    this->pendingResult_.reset();
    std::ignore = doCommit();
}

// the client greys out an ingredient for as long as the synth holds it
auto SynthTransaction::claimAndLock(CItem* item) -> ItemId
{
    // a recipe can draw several units from one stack, and the client only needs one lock packet
    const bool alreadyHeld = this->holds(item);

    const auto claimed = this->claim(this->player_, item);
    if (claimed.isSet() && !alreadyHeld)
    {
        this->player_->pushPacket<GP_SERV_COMMAND_ITEM_LIST>(item, ItemLockFlg::NoSelect);
    }

    return claimed;
}
