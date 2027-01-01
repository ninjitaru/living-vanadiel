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
#include "items/item_weapon.h"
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

constexpr uint32 kCriticalAmount = 5; // times the usual amount
constexpr size_t kMostAugments   = 4; // on equipment. The server forgets a fifth one when the player logs in again.
constexpr uint8  kHighestAugment = 32;

// A bonus that the client knows how to show. The id comes from augments.sql, where the stored value 0 means 1.
struct Bonus
{
    uint16           augment{};
    xi::Mod          mod{};
    uint8            step{}; // how much one point of it is worth
    bool             weapon{};
    bool             armor{};
    uint8            tiers{ 1 }; // the next ids carry on where this one ends
    std::string_view name;
};

constexpr std::array bonuses = {
    Bonus{ 1, xi::Mod::HP, 5, false, true, 4, "HP" },
    Bonus{ 9, xi::Mod::MP, 5, false, false, 4, "MP" },
    Bonus{ 23, xi::Mod::ACC, 2, true, true, 1, "Accuracy" },
    Bonus{ 25, xi::Mod::ATT, 2, true, true, 1, "Attack" },
    Bonus{ 27, xi::Mod::RACC, 2, false, false, 1, "Ranged Accuracy" },
    Bonus{ 29, xi::Mod::RATT, 2, false, false, 1, "Ranged Attack" },
    Bonus{ 31, xi::Mod::EVA, 2, false, true, 1, "Evasion" },
    Bonus{ 33, xi::Mod::DEF, 2, false, true, 1, "DEF" },
    Bonus{ 35, xi::Mod::MACC, 2, false, false, 1, "Magic Accuracy" },
    Bonus{ 512, xi::Mod::STR, 1, true, true, 1, "STR" },
    Bonus{ 513, xi::Mod::DEX, 1, true, true, 1, "DEX" },
    Bonus{ 514, xi::Mod::VIT, 1, true, true, 1, "VIT" },
    Bonus{ 515, xi::Mod::AGI, 1, true, true, 1, "AGI" },
    Bonus{ 516, xi::Mod::INT, 1, false, true, 1, "INT" },
    Bonus{ 517, xi::Mod::MND, 1, false, true, 1, "MND" },
    Bonus{ 518, xi::Mod::CHR, 1, false, true, 1, "CHR" },
};

constexpr Bonus meleeDamage  = { 45, xi::Mod::MAIN_DMG_RATING, 1, true, false, 1, "DMG" };
constexpr Bonus rangedDamage = { 746, xi::Mod::RANGED_DMG_RATING, 1, true, false, 1, "DMG" };

// What the closer of a skillchain and the caster of a magic burst bring
constexpr Bonus chainDamage = { 332, xi::Mod::SKILLCHAINDMG, 2, true, true, 1, "Skillchain damage" };
constexpr Bonus burstDamage = { 334, xi::Mod::MAGIC_BURST_BONUS_CAPPED, 2, true, true, 1, "Magic burst damage" };

// People wear a lot of armor but one weapon, so a piece of armor gives a quarter of that
constexpr uint32 kArmorPart = 4;

auto isForCasters(const CItemEquipment* PItem) -> bool
{
    return std::ranges::any_of(PItem->modList,
                               [](const CModifier& modifier)
                               {
                                   const auto mod = modifier.getModID();
                                   return modifier.getModAmount() > 0 && (mod == xi::Mod::INT || mod == xi::Mod::MND || mod == xi::Mod::MATT || mod == xi::Mod::MACC || mod == xi::Mod::MAGIC_DAMAGE);
                               });
}

// More of what the piece already gives, filled up with others that suit its kind
auto pickBonuses(const CItemEquipment* PItem) -> std::vector<const Bonus*>
{
    std::vector<const Bonus*> picked;
    std::vector<const Bonus*> others;
    const bool                isWeapon = PItem->isType(ITEM_WEAPON);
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
            picked.push_back(&bonus);
        }
        else if ((isWeapon && bonus.weapon) || (!isWeapon && bonus.armor))
        {
            others.push_back(&bonus);
        }
    }

    // One is for skillchains or magic bursts, and a weapon has its damage
    const auto* PWeapon   = dynamic_cast<const CItemWeapon*>(PItem);
    const bool  hasDamage = PWeapon != nullptr && PWeapon->getDamage() > 0;
    const auto  room      = kMostAugments - 1 - static_cast<size_t>(hasDamage);
    while (picked.size() > room)
    {
        picked.erase(picked.begin() + xirand::GetRandomNumber<size_t>(picked.size()));
    }

    while (picked.size() < room && !others.empty())
    {
        const auto chosen = others.begin() + xirand::GetRandomNumber<size_t>(others.size());
        picked.push_back(*chosen);
        others.erase(chosen);
    }

    if (hasDamage)
    {
        picked.insert(picked.begin(), PWeapon->isRanged() ? &rangedDamage : &meleeDamage);
    }

    if (isForCasters(PItem))
    {
        picked.push_back(&burstDamage);
    }
    else
    {
        picked.push_back(&chainDamage);
    }

    return picked;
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

void SynthTransaction::returnCrystal()
{
    crystalReturned_ = true;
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

    if (this->crystalReturned_)
    {
        if (!this->give(this->player_, xi::Container::Inventory, this->slots_[0].itemId, 1))
        {
            ShowErrorFmt("SynthTransaction: {} had no room for the returned crystal", this->player_->getName());
        }

        this->player_->pushPacket<GP_SERV_COMMAND_ITEM_SAME>(this->player_);
    }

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

// Stack by stack, for as long as there is room
void SynthTransaction::giveExtra(const CItem* item, const uint32 quantity)
{
    const auto   itemId = item->getID();
    const uint32 stack  = item->getStackSize();
    uint32       given  = 0;
    while (given < quantity)
    {
        const auto amount = std::min(quantity - given, stack);
        if (!this->give(this->player_, xi::Container::Inventory, itemId, amount))
        {
            break;
        }

        given += amount;
    }

    std::string room;
    if (given < quantity)
    {
        room = " Your bag is full.";
    }

    this->player_->pushPacket<GP_SERV_COMMAND_CHAT_STD>(this->player_, CHAT_MESSAGE_TYPE::MESSAGE_SYSTEM_3, fmt::format("Critical success! You made {} extra.{}", given, room));
}

void SynthTransaction::deliverCritical(CItem* item, const uint8 quantity)
{
    if (item->getStackSize() > 1 || !item->isType(ITEM_EQUIPMENT))
    {
        const bool usedUp = item->getStackSize() > 1 || item->isType(ITEM_USABLE);
        if (usedUp && !item->hasFlag(xi::ItemFlag::Rare))
        {
            this->giveExtra(item, quantity * (kCriticalAmount - 1));
        }

        return;
    }

    // charges and augments are stored in the same place
    auto* PEquipment = dynamic_cast<CItemEquipment*>(item);
    if (!PEquipment || PEquipment->isSubType(ITEM_CHARGED) || PEquipment->isSubType(ITEM_AUGMENTED))
    {
        return;
    }

    // 4 points at level 1, 9 at 30 and 16 at 75
    const uint32 points = 4 + PEquipment->getReqLvl() / 6;
    std::string  text;
    uint8        slot = 0;
    for (const auto* bonus : pickBonuses(PEquipment))
    {
        uint32 amount = points * bonus->step;
        if ((bonus == &chainDamage || bonus == &burstDamage) && !PEquipment->isType(ITEM_WEAPON))
        {
            amount = std::max<uint32>(amount / kArmorPart, 1);
        }

        amount          = std::min<uint32>(amount, kHighestAugment * bonus->tiers);
        const auto tier = (amount - 1) / kHighestAugment;
        PEquipment->setAugment(slot++, static_cast<uint16>(bonus->augment + tier), static_cast<uint8>((amount - 1) % kHighestAugment));
        text += fmt::format(" {}+{}", bonus->name, amount);
    }

    db::preparedStmt("UPDATE char_inventory SET extra = ? WHERE charid = ? AND location = 0 AND slot = ? LIMIT 1",
                     PEquipment->m_extra,
                     this->player_->id,
                     PEquipment->getSlotID());

    this->player_->pushPacket<GP_SERV_COMMAND_CHAT_STD>(this->player_, CHAT_MESSAGE_TYPE::MESSAGE_SYSTEM_3, fmt::format("Critical success! It has big bonuses:{}.", text));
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
