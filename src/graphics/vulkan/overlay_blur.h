#pragma once

#include "graphics/vulkan/vulkan_host_headers.h"

namespace sherdroidd::vulkan {

void SetOverlayBlur(float amount);
void RecordOverlayBlur(VkCommandBuffer commands, VkImage scene, VkExtent2D extent, VkImage scratch,
                       unsigned levels, VkImageLayout layout, PFN_vkCmdPipelineBarrier barrier, PFN_vkCmdBlitImage blit);

}
