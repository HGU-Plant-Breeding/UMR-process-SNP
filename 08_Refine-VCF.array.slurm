#!/bin/bash
##Name of Job
#SBATCH --job-name=filter1a
##maximum run time, can be left out since there is no time limit defined on the cluster
##SBATCH --time=1:00:00
##number of servers used
#SBATCH --nodes=1
##number of allowed tasks per node
#SBATCH --ntasks-per-node=1
##number of cpus used on each server
#SBATCH --cpus-per-task=8
##amount of mem per cpu
##SBATCH --mem-per-cpu=2G
##Which partition standard, all, gpu or bigmem
#SBATCH --partition=all
##direct job to specific node in partition
##SBATCH -w=default-7
##Array
#SBATCH --array=1-22
##Where to write the log file and how to call it
## %j jobnumber %x name, %a for array
#SBATCH -o ../logs/filter1a/%x_%j_%a.log

BASED=/mnt/work_data/max/umr
WD=${BASED}/flag_vcf_1a
SEEDFILE=${BASED}/ref/PN40024.v4.REF.intervalls
SEED=$(awk "NR==$SLURM_ARRAY_TASK_ID" $SEEDFILE | cut -f 1)
REF=${BASED}/ref/PN40024.v4.REF.fasta

echo "***Loading gatk and samtools***"
source ~/miniconda3/etc/profile.d/conda.sh
conda activate /mnt/tools/gatk

cd ${WD}

gatk --java-options "-Xmx24g -Xms4g" VariantFiltration \
    -R  ${REF} \
    -V ${BASED}/vcf/${SEED}.vcf.gz \
    -O ${WD}/${SEED}_flagfilt.vcf.gz \
    --filter-name "QD" \
    --filter-expression "QD < 2.0" \
    --filter-name "FS" \
    --filter-expression "FS > 60.0" \
    --filter-name "MG" \
    --filter-expression "MQ < 40.0" \
    --filter-name "MQRankSum" \
    --filter-expression "MQRankSum < -12.5" \
    --filter-name "ReadPosRankSum" \
    --filter-expression "ReadPosRankSum < -8.0"

# SNPs were filtered for quality depth< 2.0, fisher strand > 60.0, MQ < 40.0, MQRankSum < -12.5 et ReadPosRankSum < - 8.0.
# QD =	Quality by depth
#	QUAL deivieded by AD (average depth) field. Normalises the quality of a variant by coverage. Higher is better
# FS =	Fisher strand bias
#	Estimation of the strnad bias of a variant based on Fishers exact test. Outputs a phred scale p-value. The higher the output value, the more likely there is to be bias. More bias is indicative of false positive calls.
# MMQ =	MappingQuality
#	Median mapping quality of reads supporting each allele. Higher is better
# MQRankSum = Rank sum test for mapping qualities of REF versus ALT reads
#	Compares the quality of a alternate base calls versus reference base calls in a variant. 0 means equaly likeyly. positive means more likely alternate base call. neagtive more likley reference base call
#	(Only works on variants that have reads supporting reference and an alternate base)
# ReadPosRankSum = Rank sum test for relative positioning of REF versus ALT alleles within reads (ReadPosRankSum)
#	Checks wether reference or alternate basecalls have a bias towards being at the end of a sequencing read
#	0 means no bias. negative means alternate allele found more often at the end of a read. Positive reference allele found more often at the end of a read
